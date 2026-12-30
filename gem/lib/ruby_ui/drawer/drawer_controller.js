import { Controller } from "@hotwired/stimulus"

// Prefix for generated ids, unique per page (ruby-ui-drawer-1-title, …).
let drawerCount = 0

// Speeds are in px/ms. A release faster than FLICK closes the drawer or skips snap points.
const FLICK = 0.5
const FLICK_REACH_MS = 300
const MAX_FLICK = 4
const VELOCITY_WINDOW_MS = 80
// How long a flicked drawer takes to leave, as a share of the 400ms exit.
const EXIT_MS = { min: 80, max: 360 }

const INTERACTIVE = "button, a, input, select, textarea, label, [role=button]"
const POPUP = '[data-slot="drawer-popup"]'
const CONTENT = '[data-slot="drawer-content"]'
const HANDLE = '[data-slot="drawer-swipe-handle"]'

const clamp = (value, min, max) => Math.min(Math.max(value, min), max)

// Connects to data-controller="ruby-ui--drawer"
// The panel is a native <dialog>: showModal() when modal, a manual popover when
// not. The Tab loop, ARIA wiring and Turbo lifecycle match Sheet's controller.
// Swipe distances are "toward the closed edge": positive closes, whatever the side.
export default class extends Controller {
  static targets = ["content", "title", "description", "trigger"]
  static values = {
    open: { type: Boolean, default: false },
    swipeDirection: { type: String, default: "down" },
    modal: { type: String, default: "true" },
    snapPoints: { type: Array, default: [] },
    defaultSnapIndex: { type: Number, default: 0 },
    snapToSequentialPoints: { type: Boolean, default: false },
    disablePointerDismissal: { type: Boolean, default: false }
  }

  // Target callbacks (they run before connect) also cover Turbo replacing only
  // the panel while the Drawer root stays.
  contentTargetConnected(content) {
    // A Turbo cache snapshot keeps `open` but not modality; don't restore it half-open.
    if (content.open && !content.matches(":modal")) content.close()
    Object.entries(this.contentListeners).forEach(([type, listener]) => {
      // Only a non-passive touchmove can keep the browser from scrolling during a swipe.
      content.addEventListener(type, listener, { passive: type === "touchstart" })
    })
    this.wireAria()
  }

  contentTargetDisconnected(content) {
    Object.entries(this.contentListeners).forEach(([type, listener]) => content.removeEventListener(type, listener))
    this.cleanUp(content)
  }

  connect() {
    document.addEventListener("turbo:before-cache", this.handleBeforeCache)
    if (this.openValue) this.open()
  }

  disconnect() {
    document.removeEventListener("turbo:before-cache", this.handleBeforeCache)
    if (this.hasContentTarget) this.closeNow()
  }

  get isOpen() {
    // Safari 16 has no popover and throws on :popover-open, so a modal drawer never asks.
    return this.hasContentTarget && (this.contentTarget.open || (this.modalValue !== "true" && this.contentTarget.matches(":popover-open")))
  }

  // Opening and closing

  toggle(e) {
    e?.preventDefault()
    if (this.isOpen && !this.closeToken) this.dismiss()
    else this.open(e)
  }

  open(e) {
    e?.preventDefault()
    if (!this.hasContentTarget) return

    // Reopening during the exit animation invalidates the pending close.
    this.closeToken = null
    const popup = this.contentTarget
    popup.dataset.state = "open"
    popup.removeAttribute("data-ending-style")
    popup.style.removeProperty("--drawer-swipe-strength")
    if (!this.isOpen) this.show()
    this.parentDrawer = this.findParentDrawer()
    this.parentDrawer?.stack(this)
    this.setTriggersExpanded(true)
    this.announce(true)
  }

  show() {
    const popup = this.contentTarget
    const modal = this.modalValue === "true"
    popup.toggleAttribute("data-nested", Boolean(this.element.parentElement?.closest("dialog")))
    popup.setAttribute("data-starting-style", "")
    if (modal) {
      popup.showModal()
      this.scrollLocked = true
      document.body.classList.add("overflow-hidden")
    } else {
      // Unlike showModal(), a manual popover doesn't give focus back on close.
      this.returnFocusTo = document.activeElement
      popup.showPopover()
      Object.entries(this.pageListeners).forEach(([type, listener]) => document.addEventListener(type, listener))
      // On window, so a popover or tooltip inside the drawer, which listens on document, takes Esc first.
      window.addEventListener("keydown", this.handlePageKeydown)
    }
    // The browser focuses the first field, which raises the keyboard on a phone.
    // Focus the panel instead, unless the author marked a field.
    const marked = [...popup.querySelectorAll("[autofocus]")].find((el) => el.closest("dialog") === popup)
    if (!marked) popup.focus({ preventScroll: true })

    this.snapIndex = this.defaultSnapIndexValue
    this.resizeObserver = new ResizeObserver(this.measure)
    this.resizeObserver.observe(popup)
    window.addEventListener("resize", this.measure)
    this.measure()

    // Reading layout commits the starting style, so removing it plays the entry.
    popup.getBoundingClientRect()
    popup.removeAttribute("data-starting-style")
  }

  dismiss() {
    this.animateClose()
  }

  // Plays the exit transition on the panel and its ::backdrop, then closes.
  async animateClose({ strength = 1 } = {}) {
    if (this.closeToken || !this.isOpen) return

    // Each close gets its own token: a reopen or a later close replaces it, so a
    // stale animation promise never closes a newer open.
    const token = (this.closeToken = Symbol("close"))
    const popup = this.contentTarget
    this.nestedDrawer?.closeNow()
    this.stopSwipe()
    popup.dataset.state = "closed"
    popup.style.setProperty("--drawer-swipe-strength", strength)
    popup.setAttribute("data-ending-style", "")
    this.parentDrawer?.unstack(this)
    this.announce(false)
    await Promise.allSettled(this.ownAnimations().map((animation) => animation.finished))
    if (this.closeToken === token) this.closeNow()
  }

  closeNow() {
    if (!this.hasContentTarget) return

    const popup = this.contentTarget
    const hadFocus = popup.contains(document.activeElement)
    this.nestedDrawer?.closeNow()
    if (popup.open) popup.close()
    else if (this.isOpen) popup.hidePopover()
    if (hadFocus) this.returnFocusTo?.focus({ preventScroll: true })
    this.returnFocusTo = null
    this.cleanUp(popup)
  }

  // Only the panel's own animations (panel + ::backdrop), never its descendants'.
  ownAnimations() {
    return document.getAnimations().filter((animation) => animation.effect?.target === this.contentTarget)
  }

  // Safe to run twice: closeNow() calls it, and so does the native `close` event.
  cleanUp(popup) {
    this.closeToken = null
    this.touch = null
    this.swipe = null
    this.resizeObserver?.disconnect()
    window.removeEventListener("resize", this.measure)
    Object.entries(this.pageListeners).forEach(([type, listener]) => document.removeEventListener(type, listener))
    window.removeEventListener("keydown", this.handlePageKeydown)
    this.parentDrawer?.unstack(this)
    this.parentDrawer?.releaseHeight()
    this.parentDrawer = null

    // A cached snapshot must not carry open-value="true" and reopen on restore.
    this.openValue = false
    delete popup.dataset.state
    ;["starting-style", "ending-style", "swiping", "nested", "nested-drawer-open", "nested-drawer-swiping", "expanded"].forEach((name) =>
      popup.removeAttribute(`data-${name}`)
    )
    ;["swipe-strength", "swipe-movement-x", "swipe-movement-y", "swipe-progress", "overlay-progress", "snap-point-offset", "height", "frontmost-height"].forEach((name) =>
      popup.style.removeProperty(`--drawer-${name}`)
    )
    popup.style.removeProperty("--nested-drawers")

    this.releaseScroll()
    this.setTriggersExpanded(false)
    this.announce(false)
  }

  // Only release a lock this drawer took, and keep it while another RubyUI modal is
  // open (they set data-state; an app's own modal would never lift the lock).
  releaseScroll() {
    if (!this.scrollLocked) return

    this.scrollLocked = false
    if (!document.querySelector("dialog:modal[data-state]")) document.body.classList.remove("overflow-hidden")
  }

  announce(open) {
    if (Boolean(this.announcedOpen) === open) return

    this.announcedOpen = open
    this.dispatch("open-change", { detail: { open } })
  }

  // Turbo snapshots the page right after this event, so close synchronously: the
  // cache never keeps an open drawer or a locked body.
  handleBeforeCache = () => {
    if (this.isOpen) this.closeNow()
  }

  // Something else closed it: <form method="dialog"> fires `close`, hidePopover() fires `toggle`.
  handleClose = (e) => {
    // Both fire late: the drawer may already be open again.
    if (e.target !== this.contentTarget || this.isOpen) return
    this.nestedDrawer?.closeNow()
    this.cleanUp(this.contentTarget)
  }

  // The browser runs <form method="dialog"> only for a dialog opened as one, not as a popover.
  handleSubmit = (e) => {
    if (this.modalValue === "true" || e.defaultPrevented || e.target.closest("dialog") !== this.contentTarget) return
    if ((e.submitter?.getAttribute("formmethod") || e.target.getAttribute("method"))?.toLowerCase() !== "dialog") return
    e.preventDefault()
    this.dismiss()
  }

  // Esc fires `cancel`; hold the native close so the exit can play. A dismissed
  // <input type="file"> picker also fires a bubbling `cancel`; ignore it.
  handleCancel = (e) => {
    if (e.target !== this.contentTarget) return
    e.preventDefault()
    this.dismiss()
  }

  // A click on the ::backdrop reports the <dialog> as target, and so does the
  // panel's own padding, so only a press that starts and ends outside the panel counts.
  handleClick = (e) => {
    const startedOutside = this.pressStartedOutside
    this.pressStartedOutside = false
    if (this.modalValue !== "true" || e.target !== this.contentTarget) return
    if (startedOutside && this.isOutsidePanel(e) && !this.disablePointerDismissalValue) this.dismiss()
  }

  isOutsidePanel(e) {
    const rect = this.contentTarget.getBoundingClientRect()
    return e.clientX < rect.left || e.clientX > rect.right || e.clientY < rect.top || e.clientY > rect.bottom
  }

  // A non-modal drawer has no backdrop and no native Esc, so it listens to the page.

  handlePagePointerdown = (e) => {
    this.pagePressOutside = !this.element.contains(e.target)
  }

  handlePageClick = (e) => {
    const startedOutside = this.pagePressOutside
    this.pagePressOutside = false
    if (this.disablePointerDismissalValue || !startedOutside || this.element.contains(e.target)) return
    this.dismiss()
  }

  handlePageKeydown = (e) => {
    if (e.key !== "Escape" || e.defaultPrevented || this.nestedDrawer) return
    // Esc belongs to a modal opened on top of this drawer.
    if ([...document.querySelectorAll("dialog:modal")].some((dialog) => !dialog.contains(this.contentTarget))) return
    e.preventDefault()
    this.dismiss()
  }

  handleFocusout = (e) => {
    if (this.modalValue !== "false" || this.disablePointerDismissalValue) return
    if (!e.relatedTarget || this.element.contains(e.relatedTarget)) return
    this.dismiss()
  }

  // Snap points

  get vertical() {
    return ["down", "up"].includes(this.swipeDirectionValue)
  }

  // Screen direction of the closed edge along the swipe axis.
  get sign() {
    return ["down", "right"].includes(this.swipeDirectionValue) ? 1 : -1
  }

  get size() {
    return this.vertical ? this.contentTarget.offsetHeight : this.contentTarget.offsetWidth
  }

  // Action: data-ruby-ui--drawer-index-param picks the snap point.
  snapTo({ params: { index } }) {
    if (this.isOpen && index in this.snapPointsValue) this.settle(index)
  }

  // Recomputed on open and whenever the panel or the viewport changes size.
  measure = () => {
    if (!this.isOpen) return

    this.parentDrawer?.syncStack()
    if (this.nestedDrawer || this.swipe || !this.snapPointsValue.length) return
    this.snapOffsets = this.snapPointsValue.map((point) => this.size - this.snapHeight(point))
    this.applySnap()
  }

  snapHeight(point) {
    const viewport = document.documentElement.clientHeight
    let height = parseFloat(point)
    if (typeof point === "string" && point.trim().endsWith("rem")) {
      height *= parseFloat(getComputedStyle(document.documentElement).fontSize)
    } else if (typeof point === "number" && point <= 1) {
      height *= viewport
    }
    return clamp(height || 0, 0, Math.min(this.size, viewport))
  }

  // How far the panel rests from fully open.
  get restOffset() {
    return this.snapPointsValue.length ? (this.snapOffsets?.[this.snapIndex] ?? 0) : 0
  }

  applySnap() {
    const { style } = this.contentTarget
    style.setProperty("--drawer-snap-point-offset", `${this.sign * this.restOffset}px`)
    style.setProperty("--drawer-overlay-progress", this.snapProgress(this.restOffset) ?? 0)
    this.contentTarget.toggleAttribute("data-expanded", this.snapPointsValue[this.snapIndex] === 1)
  }

  // 0 at the tallest snap point, 1 at the next one down; null with fewer than two.
  snapProgress(offset) {
    if (this.snapPointsValue.length < 2) return null

    const [tallest, next] = [...this.snapOffsets].sort((a, b) => a - b)
    return next > tallest ? clamp((offset - tallest) / (next - tallest), 0, 1) : 0
  }

  settle(index) {
    const changed = index !== this.snapIndex
    this.snapIndex = index
    this.applySnap()
    if (changed) this.dispatch("snap-point-change", { detail: { index, snapPoint: this.snapPointsValue[index] } })
  }

  // Nested drawers: a parent stays open behind, scaled back, and follows the swipe.

  // Looked up on open and kept: once Turbo removes this drawer it has no ancestors.
  findParentDrawer() {
    const popup = this.element.parentElement?.closest(POPUP)
    const root = popup?.closest(`[data-controller~="${this.identifier}"]`)
    return root ? this.application.getControllerForElementAndIdentifier(root, this.identifier) : null
  }

  get nestedCount() {
    return this.nestedDrawer ? 1 + this.nestedDrawer.nestedCount : 0
  }

  get frontmostHeight() {
    return this.nestedDrawer ? this.nestedDrawer.frontmostHeight : this.contentTarget.offsetHeight
  }

  stack(drawer) {
    // Its own height is needed again on the way back, once the panel has shrunk.
    if (!this.contentTarget.style.getPropertyValue("--drawer-height")) {
      this.contentTarget.style.setProperty("--drawer-height", `${this.contentTarget.offsetHeight}px`)
    }
    this.nestedDrawer = drawer
    this.syncStack()
  }

  unstack(drawer) {
    if (this.nestedDrawer !== drawer) return

    this.followNestedSwipe(null)
    this.nestedDrawer = null
    this.syncStack()
  }

  releaseHeight() {
    if (!this.nestedDrawer && this.hasContentTarget) this.contentTarget.style.removeProperty("--drawer-height")
  }

  syncStack() {
    if (!this.hasContentTarget) return

    const { style } = this.contentTarget
    this.contentTarget.toggleAttribute("data-nested-drawer-open", this.nestedCount > 0)
    style.setProperty("--nested-drawers", this.nestedCount)
    if (this.nestedDrawer) style.setProperty("--drawer-frontmost-height", `${this.frontmostHeight}px`)
    else style.removeProperty("--drawer-frontmost-height")
    this.parentDrawer?.syncStack()
  }

  // null ends the swipe.
  followNestedSwipe(progress) {
    if (!this.hasContentTarget) return

    this.contentTarget.toggleAttribute("data-nested-drawer-swiping", progress !== null)
    this.contentTarget.style.setProperty("--drawer-swipe-progress", progress ?? 0)
    this.parentDrawer?.followNestedSwipe(progress)
  }

  // Swipe: a mouse or pen drags the handle or the panel's edge, so text stays
  // selectable; a finger drags from anywhere.

  canSwipe(e) {
    return this.isOpen && !this.closeToken && !this.nestedDrawer &&
      e.target.closest("dialog") === this.contentTarget &&
      !e.target.closest("[data-swipe-ignore]")
  }

  position(point) {
    return this.sign * (this.vertical ? point.clientY : point.clientX)
  }

  handlePointerdown = (e) => {
    // A press while a nested drawer is open is for that one; it may be closed by the time the click lands.
    this.pressStartedOutside = !this.nestedDrawer && e.target === this.contentTarget && this.isOutsidePanel(e)
    if (e.pointerType === "touch" || e.button !== 0 || this.pressStartedOutside || !this.canSwipe(e)) return
    if (!e.target.closest(HANDLE) && e.target.closest(`${CONTENT}, ${INTERACTIVE}`)) return

    this.contentTarget.setPointerCapture(e.pointerId)
    this.startSwipe(e, e.timeStamp)
    this.swipe.byPointer = true
  }

  handlePointermove = (e) => {
    if (e.pointerType !== "touch" && this.swipe) this.moveSwipe(e, e.timeStamp)
  }

  handlePointerup = (e) => {
    if (e.pointerType !== "touch" && this.swipe) this.endSwipe(e.timeStamp)
  }

  handlePointercancel = (e) => {
    if (e.pointerType !== "touch" && this.swipe) this.stopSwipe()
  }

  handleTouchstart = (e) => {
    this.touch = null
    // A pen also fires touch events; its pointer events already drive the swipe.
    if (this.swipe?.byPointer) return
    if (this.swipe) return this.stopSwipe()
    if (e.touches.length !== 1 || !this.canSwipe(e) || this.isOutsidePanel(e.touches[0])) return
    if (e.target.closest("input[type=range]")) return

    const { clientX, clientY } = e.touches[0]
    this.touch = {
      last: { clientX, clientY },
      scrollers: this.scrollers(e.target, this.vertical),
      crossScroller: this.scrollers(e.target, !this.vertical).length > 0
    }
  }

  handleTouchmove = (e) => {
    if (this.swipe?.byPointer) return e.cancelable && e.preventDefault()

    const point = e.touches[0]
    if (this.touch && !this.swipe && this.touchStartsSwipe(e, point)) this.startSwipe(this.touch.last, e.timeStamp)
    if (this.touch) this.touch.last = { clientX: point.clientX, clientY: point.clientY }
    if (!this.touch || !this.swipe) return

    if (e.cancelable) e.preventDefault()
    this.moveSwipe(point, e.timeStamp)
  }

  // Native scrolling comes first: a swipe takes over only when the content is
  // already at its edge, and never from a sideways scroll or a text selection.
  touchStartsSwipe(e, point) {
    const { last, scrollers, crossScroller } = this.touch
    const dx = Math.abs(point.clientX - last.clientX)
    const dy = Math.abs(point.clientY - last.clientY)
    const along = this.vertical ? dy : dx
    const across = this.vertical ? dx : dy
    if (!e.cancelable || this.hasSelection() || (across > along && crossScroller)) {
      this.touch = null
      return false
    }
    if (along === 0 || across > along) return false
    if (!scrollers.length) return true
    return this.position(point) > this.position(last) && scrollers.every((el) => this.isAtEdge(el))
  }

  handleTouchend = (e) => {
    const swiping = this.touch && this.swipe
    this.touch = null
    if (swiping) this.endSwipe(e.timeStamp)
  }

  handleTouchcancel = () => {
    this.touch = null
    if (this.swipe) this.stopSwipe()
  }

  scrollers(element, vertical) {
    const found = []
    for (let el = element; el && el !== this.contentTarget; el = el.parentElement) {
      const overflow = getComputedStyle(el)[vertical ? "overflowY" : "overflowX"]
      const scrolls = vertical ? el.scrollHeight > el.clientHeight : el.scrollWidth > el.clientWidth
      if (scrolls && /auto|scroll/.test(overflow)) found.push(el)
    }
    return found
  }

  // Nothing left to scroll in the direction the finger moves to close.
  isAtEdge(el) {
    const max = this.vertical ? el.scrollHeight - el.clientHeight : el.scrollWidth - el.clientWidth
    let offset = this.vertical ? el.scrollTop : el.scrollLeft
    // In a right-to-left scroller scrollLeft runs from -max to 0.
    if (!this.vertical && getComputedStyle(el).direction === "rtl") offset += max
    return this.sign > 0 ? offset < 1 : offset > max - 1
  }

  hasSelection() {
    const active = document.activeElement
    if (this.contentTarget.contains(active) && active.matches("input, textarea") && active.selectionStart < active.selectionEnd) return true

    const selection = document.getSelection()
    return Boolean(selection && !selection.isCollapsed && selection.containsNode(this.contentTarget, true))
  }

  startSwipe(point, time) {
    const origin = this.position(point)
    // Grabbed while still moving: keep it under the pointer instead of jumping to rest.
    const matrix = new DOMMatrixReadOnly(getComputedStyle(this.contentTarget).transform)
    const current = this.sign * (this.vertical ? matrix.m42 : matrix.m41)
    this.swipe = { origin, delta: 0, grabbed: current - this.restOffset, size: this.size, samples: [{ time, position: origin }] }
  }

  moveSwipe(point, time) {
    const { swipe } = this
    const position = this.position(point)
    swipe.delta = position - swipe.origin
    swipe.samples = [...swipe.samples.filter((sample) => time - sample.time <= VELOCITY_WINDOW_MS), { time, position }]
    if (swipe.delta === 0 && !swipe.moved) return

    swipe.moved = true
    // Past fully open the panel resists: it follows by the square root of the overshoot.
    const target = this.restOffset + swipe.grabbed + swipe.delta
    const offset = target < 0 ? -Math.sqrt(-target) : target
    // 0 at rest, 1 fully closed. The overlay follows the snap points instead, when there are any.
    const closed = clamp((offset - this.restOffset) / Math.max(swipe.size - this.restOffset, 1), 0, 1)
    const { style } = this.contentTarget
    this.contentTarget.setAttribute("data-swiping", "")
    style.setProperty(`--drawer-swipe-movement-${this.vertical ? "y" : "x"}`, `${this.sign * (offset - this.restOffset)}px`)
    style.setProperty("--drawer-overlay-progress", this.snapProgress(offset) ?? closed)
    this.parentDrawer?.followNestedSwipe(closed)
  }

  // px/ms toward the closed edge at release; a pause before letting go is not a flick.
  velocity(time) {
    const samples = this.swipe.samples.filter((sample) => time - sample.time <= VELOCITY_WINDOW_MS)
    if (samples.length < 2) return 0

    const [first, last] = [samples[0], samples[samples.length - 1]]
    return (last.position - first.position) / Math.max(last.time - first.time, 1)
  }

  endSwipe(time) {
    const { delta, size, moved } = this.swipe
    if (!moved) return this.stopSwipe()

    const velocity = this.velocity(time)
    const target = this.snapPointsValue.length
      ? this.snapTarget(delta, velocity)
      : delta > 0 && (velocity >= FLICK || delta > size / 2) ? "close" : null

    if (target === "close") return this.animateClose({ strength: this.exitStrength(velocity) })
    this.stopSwipe()
    if (target !== null) this.settle(target)
  }

  // The snap point to rest at, or "close" when the closed edge is nearer.
  snapTarget(delta, velocity) {
    const { size } = this.swipe
    const dragged = clamp(this.restOffset + delta, 0, size)
    const flicked = Math.abs(velocity) >= FLICK && Math.sign(velocity) === Math.sign(delta)

    if (this.snapToSequentialPointsValue) {
      const nearest = this.nearestSnap(dragged)
      if (!flicked || nearest !== this.snapIndex) return this.closeOrSnap(dragged, nearest)
      // A flick moves one point over, or closes from the last one.
      const next = this.snapOffsets
        .map((offset, index) => ({ offset, index }))
        .filter(({ offset }) => (delta > 0 ? offset > this.restOffset : offset < this.restOffset))
        .sort((a, b) => Math.abs(a.offset - this.restOffset) - Math.abs(b.offset - this.restOffset))[0]
      return next?.index ?? (delta > 0 ? "close" : this.snapIndex)
    }

    if (flicked && delta > 0) return "close"
    const reached = flicked ? clamp(dragged + clamp(velocity, -MAX_FLICK, MAX_FLICK) * FLICK_REACH_MS, 0, size) : dragged
    return this.closeOrSnap(reached, this.nearestSnap(reached))
  }

  nearestSnap(offset) {
    const distances = this.snapOffsets.map((snap) => Math.abs(snap - offset))
    return distances.indexOf(Math.min(...distances))
  }

  closeOrSnap(offset, index) {
    return this.swipe.size - offset < Math.abs(this.snapOffsets[index] - offset) ? "close" : index
  }

  // A fast flick finishes the exit at about the finger's speed.
  exitStrength(velocity) {
    const remaining = this.swipe.size - this.restOffset - this.swipe.delta
    if (velocity <= 0.2 || remaining <= 0) return 1

    const duration = clamp(remaining / Math.min(velocity, MAX_FLICK), EXIT_MS.min, EXIT_MS.max)
    return 0.1 + (0.9 * (duration - EXIT_MS.min)) / (EXIT_MS.max - EXIT_MS.min)
  }

  // Lets go: the panel transitions from where it is to its resting place, or out.
  stopSwipe() {
    if (!this.swipe) return

    this.swipe = null
    const popup = this.contentTarget
    // Commit the dragged position first, so there is something to transition from.
    popup.getBoundingClientRect()
    popup.removeAttribute("data-swiping")
    popup.style.removeProperty("--drawer-swipe-movement-x")
    popup.style.removeProperty("--drawer-swipe-movement-y")
    popup.style.setProperty("--drawer-overlay-progress", this.snapProgress(this.restOffset) ?? 0)
    this.parentDrawer?.followNestedSwipe(null)
  }

  // Focus and ARIA

  // Native <dialog> lets Tab leave the last control for the browser UI before it
  // wraps. Keep focus cycling inside, as the APG dialog pattern asks.
  handleKeydown = (e) => {
    if (this.modalValue === "false") return
    if (e.key !== "Tab" || e.defaultPrevented || e.altKey || e.ctrlKey || e.metaKey) return
    // A nested dialog handles its own Tab.
    if (e.target.closest("dialog") !== this.contentTarget) return

    const tabbables = this.tabbables()
    if (tabbables.length === 0) {
      e.preventDefault()
      return
    }

    const first = tabbables[0]
    const last = tabbables[tabbables.length - 1]
    const active = document.activeElement
    if (e.shiftKey && (active === first || active === this.contentTarget)) {
      e.preventDefault()
      last.focus()
    } else if (!e.shiftKey && active === last) {
      e.preventDefault()
      first.focus()
    }
  }

  // Candidates in the browser's sequential focus order: positive tabindex first,
  // ascending, then tabindex 0 in DOM order (Array#sort is stable).
  tabbables() {
    const selector = "a[href], area[href], button, input, select, textarea, iframe, object, embed, summary, audio[controls], video[controls], [contenteditable], [tabindex]"
    return [...this.contentTarget.querySelectorAll(selector)]
      .filter((el) =>
        this.inTabOrder(el) &&
        !el.matches(":disabled") && // also covers controls inside fieldset[disabled]
        !el.closest("[inert]") &&
        el.closest("dialog") === this.contentTarget &&
        this.isVisible(el)
      )
      .sort((a, b) => {
        const ta = Math.max(a.tabIndex, 0)
        const tb = Math.max(b.tabIndex, 0)
        if (ta === tb) return 0
        if (ta === 0) return 1
        if (tb === 0) return -1
        return ta - tb
      })
  }

  // An explicit tabindex decides; otherwise the element is natively focusable.
  // `tabIndex` reads -1 for an editing host and (in Chromium and WebKit) for
  // <embed>, yet Tab reaches both. A contenteditable inside another is skipped.
  inTabOrder(el) {
    if (el.hasAttribute("tabindex")) return el.tabIndex >= 0
    if (el.isContentEditable) return !el.parentElement?.isContentEditable
    return el.localName === "embed" || el.tabIndex >= 0
  }

  // checkVisibility() landed in Safari 17.4; older engines fall back to layout boxes.
  isVisible(el) {
    if (typeof el.checkVisibility === "function") return el.checkVisibility({ visibilityProperty: true })
    return el.getClientRects().length > 0 && getComputedStyle(el).visibility === "visible"
  }

  contentListeners = {
    close: this.handleClose,
    toggle: this.handleClose,
    cancel: this.handleCancel,
    click: this.handleClick,
    submit: this.handleSubmit,
    keydown: this.handleKeydown,
    focusout: this.handleFocusout,
    pointerdown: this.handlePointerdown,
    pointermove: this.handlePointermove,
    pointerup: this.handlePointerup,
    pointercancel: this.handlePointercancel,
    touchstart: this.handleTouchstart,
    touchmove: this.handleTouchmove,
    touchend: this.handleTouchend,
    touchcancel: this.handleTouchcancel
  }

  // Added only while a non-modal drawer is open.
  pageListeners = {
    pointerdown: this.handlePagePointerdown,
    click: this.handlePageClick
  }

  // Names the dialog after its title/description and ties each trigger to it.
  // Never overwrites ids or ARIA the author already set.
  wireAria() {
    const dialog = this.contentTarget
    const prefix = `ruby-ui-drawer-${++drawerCount}`
    const contentId = this.ensureId(dialog, `${prefix}-content`)

    const title = this.ownTarget(this.titleTargets)
    if (title) {
      const titleId = this.ensureId(title, `${prefix}-title`)
      if (!dialog.hasAttribute("aria-labelledby") && !dialog.hasAttribute("aria-label")) {
        dialog.setAttribute("aria-labelledby", titleId)
      }
    }

    const description = this.ownTarget(this.descriptionTargets)
    if (description) {
      const descriptionId = this.ensureId(description, `${prefix}-description`)
      if (!dialog.hasAttribute("aria-describedby")) {
        dialog.setAttribute("aria-describedby", descriptionId)
      }
    }

    this.contentId = contentId
    this.triggerTargets.forEach((trigger) => this.wireTrigger(trigger))
  }

  // Also wires triggers added after the panel connected.
  triggerTargetConnected(trigger) {
    this.wireTrigger(trigger)
  }

  wireTrigger(trigger) {
    const control = this.triggerControl(trigger)
    if (!control) return

    if (!control.hasAttribute("aria-haspopup")) control.setAttribute("aria-haspopup", "dialog")
    // Before the panel connects there is nothing to point at yet; wireAria comes back.
    if (this.hasContentTarget && this.contentId) this.setExpanded(control, this.isOpen)
  }

  // First target that lives inside this controller's own <dialog>.
  ownTarget(targets) {
    return targets.find((target) => this.contentTarget.contains(target))
  }

  ensureId(element, id) {
    if (!element.id) element.id = id
    return element.id
  }

  // The element that carries the trigger's role: a button/link inside the
  // trigger wrapper, or the menuitem/button that wraps it. A role-less wrapper
  // gets no ARIA. The `closest` lookup climbs above the Drawer root, as Dialog's
  // does, so a menu item that wraps the Drawer carries the ARIA.
  triggerControl(trigger) {
    return trigger.querySelector("button, a[href], [role=button]") || trigger.closest("[role=menuitem], [role=button]")
  }

  triggerControls() {
    return this.triggerTargets.map((trigger) => this.triggerControl(trigger)).filter(Boolean)
  }

  // aria-controls is set only while open, as Base UI does. On close only a value
  // pointing at this dialog is removed; one pointing elsewhere is the author's and
  // stays. No state is kept, so a trigger added later or a reconnect (Turbo cache)
  // behaves the same.
  setTriggersExpanded(expanded) {
    this.triggerControls().forEach((control) => this.setExpanded(control, expanded))
  }

  setExpanded(control, expanded) {
    control.setAttribute("aria-expanded", String(expanded))
    if (expanded && !control.hasAttribute("aria-controls")) {
      control.setAttribute("aria-controls", this.contentId)
    } else if (!expanded && control.getAttribute("aria-controls") === this.contentId) {
      control.removeAttribute("aria-controls")
    }
  }
}
