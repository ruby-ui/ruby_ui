# frozen_string_literal: true

module RubyUI
  class DrawerFooter < Base
    # Keeps the buttons above the iPhone home bar on pages with viewport-fit=cover.
    SAFE_AREA_CLASS = "pb-[max(1rem,env(safe-area-inset-bottom))]"

    def view_template(&)
      div(**attrs, class: TAILWIND_MERGER.merge([base_class, attrs[:class]]), &)
    end

    private

    def base_class
      ["mt-auto flex shrink-0 flex-col gap-2 p-4 pt-0", (SAFE_AREA_CLASS unless opens_from_top?)]
    end

    def opens_from_top?
      context[:ruby_ui_drawer]&.dig(:swipe_direction) == :up
    end

    def default_attrs
      {data: {slot: "drawer-footer"}}
    end
  end
end
