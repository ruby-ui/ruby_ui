# frozen_string_literal: true

module RubyUI
  # Wraps the element that closes the sheet. `contents` keeps the wrapper out of
  # layout, so a button inside SheetFooter lays out as a direct child.
  class SheetClose < Base
    def view_template(&)
      div(**attrs, &)
    end

    private

    def default_attrs
      {
        data: {
          slot: "sheet-close",
          action: "click->ruby-ui--sheet#dismiss"
        },
        class: "contents"
      }
    end
  end
end
