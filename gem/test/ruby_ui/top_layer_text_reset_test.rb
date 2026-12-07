# frozen_string_literal: true

require "test_helper"

# Content rendered in the top layer (<dialog> / popover) still inherits CSS
# from its DOM parent, e.g. text-align and white-space from a TableCell.
# Each content root resets both so it renders the same wherever it is declared.
class RubyUI::TopLayerTextResetTest < ComponentTest
  COMPONENTS = %i[
    DialogContent AlertDialogContent SheetContent
    ComboboxContent SelectContent PopoverContent HoverCardContent TooltipContent
    DropdownMenuContent DropdownMenuSubContent ContextMenuContent
    ToastRegion
  ].freeze

  COMPONENTS.each do |name|
    define_method(:"test_#{name}_resets_inherited_text_align_and_white_space") do
      classes = root_classes(phlex { RubyUI.public_send(name) { "Body" } }, name)

      assert_includes classes, "text-start"
      assert_includes classes, "whitespace-normal"
    end

    define_method(:"test_#{name}_lets_caller_override_text_align") do
      classes = root_classes(phlex { RubyUI.public_send(name, class: "text-right") { "Body" } }, name)

      assert_includes classes, "text-right"
      refute_includes classes, "text-start"
    end
  end

  private

  # The root is the first element carrying our reset or the caller's override;
  # TooltipContent wraps it in a <template>, so skip that tag.
  def root_classes(html, name)
    tag = html.scan(/<(\w+)[^>]*\sclass="([^"]*)"/).find { |t, _| t != "template" }
    assert tag, "#{name} rendered no element with a class"
    tag[1].split
  end
end
