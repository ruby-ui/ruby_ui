# frozen_string_literal: true

module RubyUI
  # The drawer panel: a native <dialog> rendered in place. A modal drawer opens
  # with showModal(), so the browser makes the page behind inert; a non-modal one
  # is a manual popover, which puts it above the page without blocking it.
  #
  # The controller drives the CSS variables and the data-* states below; the
  # names are the ones Base UI and shadcn use.
  class DrawerContent < Base
    DIRECTION_CLASS = {
      down: "inset-x-0 bottom-0 top-auto origin-bottom rounded-t-xl border-t after:top-full " \
        "[--closed-transform:translate3d(0,calc(100%+var(--drawer-inset,0px)+2px),0)] " \
        "[--translate-y:calc(var(--drawer-snap-point-offset,0px)+var(--drawer-swipe-movement-y,0px)-var(--stack-peek-offset)-(var(--stack-shrink)*var(--stack-height)))]",
      up: "inset-x-0 top-0 bottom-auto origin-top rounded-b-xl border-b after:bottom-full " \
        "[--closed-transform:translate3d(0,calc(-100%-var(--drawer-inset,0px)-2px),0)] " \
        "[--translate-y:calc(var(--drawer-snap-point-offset,0px)+var(--drawer-swipe-movement-y,0px)+var(--stack-peek-offset)+(var(--stack-shrink)*var(--stack-height)))]",
      left: "inset-y-0 left-0 right-auto origin-left rounded-r-xl border-r after:right-full " \
        "[--closed-transform:translate3d(calc(-100%-var(--drawer-inset,0px)-2px),0,0)] " \
        "[--translate-x:calc(var(--drawer-swipe-movement-x,0px)+var(--stack-peek-offset)+(var(--stack-shrink)*100%))]",
      right: "inset-y-0 right-0 left-auto origin-right rounded-l-xl border-l after:left-full " \
        "[--closed-transform:translate3d(calc(100%+var(--drawer-inset,0px)+2px),0,0)] " \
        "[--translate-x:calc(var(--drawer-swipe-movement-x,0px)-var(--stack-peek-offset)-(var(--stack-shrink)*100%))]"
    }.freeze

    AXIS_CLASS = {
      y: "flex-col after:inset-x-0 after:h-(--bleed) data-nested-drawer-open:h-(--stack-height) " \
        "[--drawer-content-width:auto] [--drawer-content-max-height:calc(100dvh-6rem)]",
      x: "flex-row after:inset-y-0 after:w-(--bleed) " \
        "[--drawer-content-width:75%] sm:[--drawer-content-width:24rem] [--drawer-content-max-height:none]"
    }.freeze

    # A nested drawer sits inside its parent's <dialog>, so it would inherit the
    # parent's values; each drawer starts from its own.
    RESET_CLASS = "[--drawer-inset:0px] [--drawer-bleed-background:var(--color-popover)] [--drawer-height:initial] [--drawer-frontmost-height:initial] " \
      "[--drawer-snap-point-offset:0px] [--drawer-swipe-movement-x:0px] [--drawer-swipe-movement-y:0px] [--drawer-swipe-progress:0] [--drawer-swipe-strength:1] " \
      "[--drawer-overlay-progress:0] [--drawer-overlay-min-opacity:0] [--nested-drawers:0] [--translate-x:0px] [--translate-y:0px]"

    BACKDROP_CLASS = "not-data-nested:backdrop:bg-black/10 not-data-nested:supports-backdrop-filter:backdrop:backdrop-blur-xs data-nested:backdrop:bg-transparent " \
      "backdrop:opacity-[max(var(--drawer-overlay-min-opacity,0),calc(1-var(--drawer-overlay-progress,0)))] backdrop:transition-opacity backdrop:duration-450 backdrop:ease-[cubic-bezier(0.32,0.72,0,1)] " \
      "data-starting-style:backdrop:opacity-0 data-swiping:backdrop:duration-0 data-ending-style:backdrop:opacity-0 data-ending-style:backdrop:duration-[calc(var(--drawer-swipe-strength,1)*400ms)] " \
      "motion-reduce:backdrop:transition-none"

    def view_template(&)
      dialog(**mix(panel_attrs, attrs), class: TAILWIND_MERGER.merge([panel_class, attrs[:class]])) do
        DrawerSwipeHandle() if options[:show_swipe_handle]
        div(
          data: {slot: "drawer-content"},
          class: "flex min-h-0 flex-1 flex-col overflow-hidden overscroll-contain rounded-[inherit] transition-opacity duration-300 ease-[cubic-bezier(0.45,1.005,0,1.005)] select-text " \
            "[[data-nested-drawer-open]>&]:opacity-0 [[data-nested-drawer-swiping]>&]:opacity-100 [[data-swiping]>&]:select-none",
          &
        )
      end
    end

    private

    def options
      context[:ruby_ui_drawer] || {}
    end

    def direction
      options[:swipe_direction] || :down
    end

    def axis
      %i[down up].include?(direction) ? :y : :x
    end

    def modal
      options.fetch(:modal, true)
    end

    def panel_attrs
      {
        popover: (modal == true) ? nil : "manual",
        data: {
          swipe_direction: direction,
          swipe_axis: axis,
          snap_points: options[:snap_points] ? "" : nil
        }
      }
    end

    def panel_class
      [
        RESET_CLASS,
        # <dialog> UA styles: max width/height, fit-content size and overflow.
        "group/drawer-popup fixed z-50 m-(--drawer-inset,0px) h-(--drawer-content-height) max-h-(--drawer-content-max-height,none) min-h-0 w-(--drawer-content-width,auto) max-w-none overflow-visible open:flex not-open:hidden",
        "bg-popover text-start text-sm whitespace-normal text-popover-foreground outline-none select-none [interpolate-size:allow-keywords]",
        "transform-[translate3d(var(--translate-x,0px),var(--translate-y,0px),0)_scale(var(--stack-scale))] will-change-transform transition-[transform,height,opacity,filter] duration-450 ease-[cubic-bezier(0.22,1,0.36,1)] motion-reduce:transition-none",
        # Fills the gap behind the panel when a swipe overshoots.
        "after:pointer-events-none after:absolute after:bg-(--drawer-bleed-background,var(--color-popover))",
        "data-nested-drawer-open:overflow-hidden data-nested-drawer-open:brightness-95",
        # Stack of nested drawers.
        "[--bleed:3rem] [--peek:1rem] [--stack-height:var(--drawer-frontmost-height,var(--drawer-height,0px))] [--stack-peek-offset:max(0px,calc((var(--nested-drawers)-var(--stack-progress))*var(--peek)))] [--stack-progress:clamp(0,var(--drawer-swipe-progress),1)] [--stack-scale-base:max(0,calc(1-(var(--nested-drawers)*var(--stack-step))))] [--stack-scale:clamp(0,calc(var(--stack-scale-base)+(var(--stack-step)*var(--stack-progress))),1)] [--stack-shrink:calc(1-var(--stack-scale))] [--stack-step:0.05]",
        # Enter, exit and swipe.
        "data-starting-style:transform-(--closed-transform) data-swiping:duration-0 data-nested-drawer-swiping:duration-0 data-ending-style:transform-(--closed-transform) data-ending-style:opacity-[0.9999] data-ending-style:duration-[calc(var(--drawer-swipe-strength)*400ms)]",
        AXIS_CLASS.fetch(axis),
        DIRECTION_CLASS.fetch(direction),
        options[:snap_points] ? "[--drawer-content-height:100dvh] [--drawer-overlay-min-opacity:0.5]" : "[--drawer-content-height:var(--drawer-height,auto)]",
        (BACKDROP_CLASS if modal == true)
      ]
    end

    def default_attrs
      {
        # Focus lands on the panel on open, as in Base UI.
        tabindex: "-1",
        data: {
          slot: "drawer-popup",
          ruby_ui__drawer_target: "content"
        }
      }
    end
  end
end
