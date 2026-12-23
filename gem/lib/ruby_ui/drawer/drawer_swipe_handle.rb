# frozen_string_literal: true

module RubyUI
  # Decorative grip. Drawer renders it with show_swipe_handle: true; the whole
  # panel can be swiped by touch, and this is what a mouse drags.
  class DrawerSwipeHandle < Base
    Y_CLASS = "h-3 w-full justify-center after:h-1.5 after:w-[100px]"
    X_CLASS = "h-full w-3 items-center after:h-[100px] after:w-1.5"
    DIRECTION_CLASS = {
      down: "#{Y_CLASS} items-end",
      up: "#{Y_CLASS} order-last items-start",
      left: "#{X_CLASS} order-last justify-start",
      right: "#{X_CLASS} justify-end"
    }.freeze

    def view_template
      div(**attrs, class: TAILWIND_MERGER.merge([base_class, DIRECTION_CLASS.fetch(direction), attrs[:class]]))
    end

    private

    def direction
      context.dig(:ruby_ui_drawer, :swipe_direction) || :down
    end

    def base_class
      "relative z-10 flex shrink-0 cursor-grab transition-opacity duration-200 after:block after:shrink-0 after:rounded-full after:bg-muted active:cursor-grabbing " \
        "[[data-nested-drawer-open]>&]:opacity-0 [[data-nested-drawer-swiping]>&]:opacity-100"
    end

    def default_attrs
      {
        data: {slot: "drawer-swipe-handle"},
        aria_hidden: "true"
      }
    end
  end
end
