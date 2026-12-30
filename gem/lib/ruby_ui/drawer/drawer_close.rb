# frozen_string_literal: true

module RubyUI
  # Wraps the element that closes the drawer. `contents` keeps the wrapper out of
  # layout, so a button inside DrawerFooter lays out as a direct child.
  class DrawerClose < Base
    def view_template(&)
      div(**attrs, &)
    end

    private

    def default_attrs
      {
        data: {
          slot: "drawer-close",
          action: "click->ruby-ui--drawer#dismiss"
        },
        class: "contents"
      }
    end
  end
end
