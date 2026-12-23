# frozen_string_literal: true

module RubyUI
  # Wraps the element that opens the drawer. The controller puts
  # aria-haspopup/aria-expanded/aria-controls on the button or link inside.
  # `contents` lets a nested trigger stretch in DrawerFooter like shadcn's.
  class DrawerTrigger < Base
    def view_template(&)
      div(**attrs, &)
    end

    private

    def default_attrs
      {
        data: {
          slot: "drawer-trigger",
          ruby_ui__drawer_target: "trigger",
          action: "click->ruby-ui--drawer#toggle"
        },
        class: "contents"
      }
    end
  end
end
