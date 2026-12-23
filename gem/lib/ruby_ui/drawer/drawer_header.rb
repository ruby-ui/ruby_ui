# frozen_string_literal: true

module RubyUI
  class DrawerHeader < Base
    # shadcn also lists md:text-left, but its centering rule is more specific and
    # wins at every width.
    def view_template(&)
      div(**attrs, class: TAILWIND_MERGER.merge([("text-center" if vertical?), attrs[:class]]), &)
    end

    private

    def vertical?
      %i[down up].include?(context.dig(:ruby_ui_drawer, :swipe_direction) || :down)
    end

    def default_attrs
      {
        data: {slot: "drawer-header"},
        class: "flex shrink-0 flex-col gap-0.5 p-4 pb-0 md:gap-1.5"
      }
    end
  end
end
