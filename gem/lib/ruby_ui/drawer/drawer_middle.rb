# frozen_string_literal: true

module RubyUI
  # Body between header and footer, scrolling when the content is taller than
  # the drawer. shadcn has no part for it; its examples wrap the body in
  # <div className="flex-1 overflow-y-auto p-4">, which this mirrors.
  class DrawerMiddle < Base
    def view_template(&)
      div(**attrs, &)
    end

    private

    def default_attrs
      {
        class: "flex-1 overflow-y-auto p-4"
      }
    end
  end
end
