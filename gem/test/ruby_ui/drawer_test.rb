# frozen_string_literal: true

require "test_helper"

class RubyUI::DrawerTest < ComponentTest
  def drawer(content: {}, **options, &block)
    phlex do
      RubyUI.Drawer(**options) do
        RubyUI.DrawerTrigger { RubyUI.Button { "Open" } }
        RubyUI.DrawerContent(**content) do
          RubyUI.DrawerHeader do
            RubyUI.DrawerTitle { "Edit profile" }
            RubyUI.DrawerDescription { "Make changes here." }
          end
          RubyUI.DrawerMiddle { "drawer body" }
          RubyUI.DrawerFooter do
            RubyUI.DrawerClose { RubyUI.Button { "Cancel" } }
          end
          block&.call
        end
      end
    end
  end

  def panel(output)
    output[/<dialog[^>]*>/]
  end

  def test_render_with_all_items
    output = drawer(show_swipe_handle: true)

    %w[drawer drawer-trigger drawer-popup drawer-swipe-handle drawer-content drawer-header drawer-title drawer-description drawer-footer drawer-close].each do |slot|
      assert_includes output, %(data-slot="#{slot}"), "missing data-slot=#{slot}"
    end
    assert_includes output, "drawer body"
  end

  # A native <dialog> rendered in place: no <template> clone into <body>.
  def test_content_is_a_native_dialog_in_place
    output = drawer

    assert_includes panel(output), %(data-ruby-ui--drawer-target="content")
    refute_includes panel(output), "popover="
    refute_includes output, "<template"
  end

  def test_defaults_match_shadcn
    output = drawer

    assert_includes output, %(data-ruby-ui--drawer-open-value="false")
    assert_includes output, %(data-ruby-ui--drawer-swipe-direction-value="down")
    assert_includes output, %(data-ruby-ui--drawer-snap-points-value="[]")
    assert_includes output, %(data-ruby-ui--drawer-modal-value="true")
    assert_includes panel(output), "[--drawer-content-height:var(--drawer-height,auto)]"
    refute_includes output, "drawer-swipe-handle"
    refute_includes panel(output), "data-snap-points"
  end

  def test_open
    assert_includes drawer(open: true), %(data-ruby-ui--drawer-open-value="true")
  end

  def test_swipe_direction_sets_the_edge
    {down: ["bottom-0", "border-t", "y"], up: ["top-0", "border-b", "y"], left: ["left-0", "border-r", "x"], right: ["right-0", "border-l", "x"]}.each do |direction, (edge, border, axis)|
      dialog = panel(drawer(swipe_direction: direction))

      assert_includes dialog, %(data-swipe-direction="#{direction}")
      assert_includes dialog, %(data-swipe-axis="#{axis}")
      assert_match(/ #{edge} /, dialog)
      assert_match(/ #{border} /, dialog)
    end
  end

  def test_header_is_centered_only_in_a_vertical_drawer
    assert_match(/class="[^"]*text-center[^"]*"[^>]*data-slot="drawer-header"|data-slot="drawer-header"[^>]*class="[^"]*text-center/, drawer)
    refute_includes drawer(swipe_direction: :right), "text-center"
  end

  def test_snap_points
    output = drawer(snap_points: ["24rem", 1], default_snap_point: 1)

    assert_includes output, %(data-ruby-ui--drawer-snap-points-value="[&quot;24rem&quot;,1]")
    assert_includes output, %(data-ruby-ui--drawer-default-snap-index-value="1")
    assert_includes panel(output), "data-snap-points"
    assert_includes panel(output), "[--drawer-content-height:100dvh]"
  end

  def test_snap_points_are_vertical_only
    output = drawer(snap_points: [0.5], swipe_direction: :left)

    assert_includes output, %(data-ruby-ui--drawer-snap-points-value="[]")
    refute_includes panel(output), "data-snap-points"
  end

  def test_non_modal_is_a_manual_popover_without_backdrop
    {false => "false", :trap_focus => "trap-focus", "trap-focus" => "trap-focus"}.each do |modal, value|
      output = drawer(modal: modal)

      assert_includes output, %(data-ruby-ui--drawer-modal-value="#{value}")
      assert_includes panel(output), %(popover="manual")
      refute_includes panel(output), "backdrop:"
    end
  end

  def test_nested_drawer_keeps_its_own_options
    output = phlex do
      RubyUI.Drawer(swipe_direction: :right) do
        RubyUI.DrawerContent do
          RubyUI.Drawer(show_swipe_handle: true) { RubyUI.DrawerContent { "inner" } }
          RubyUI.DrawerHeader { "outer header" }
        end
      end
    end

    assert_equal %w[right down], output.scan(/data-swipe-direction="(\w+)"/).flatten
    assert_equal 1, output.scan("drawer-swipe-handle").size
    refute_includes output, "text-center"
  end

  def test_caller_classes_win
    dialog = panel(drawer(content: {class: "h-[50vh] max-h-none border-t-4"}))

    assert_includes dialog, "h-[50vh]"
    refute_includes dialog, " h-(--drawer-content-height)"
    refute_includes dialog, "max-h-(--drawer-content-max-height,none)"
  end

  def test_footer_keeps_clear_of_the_home_bar
    safe_area = "pb-[max(1rem,env(safe-area-inset-bottom))]"

    %i[down left right].each { |direction| assert_includes drawer(swipe_direction: direction), safe_area }
    refute_includes drawer(swipe_direction: :up), safe_area
  end

  def test_footer_class_overrides_the_padding
    footer = phlex { RubyUI.DrawerFooter(class: "p-2") { "x" } }

    assert_includes footer, "p-2"
    refute_includes footer, "safe-area-inset-bottom"
  end

  def test_invalid_options
    assert_raises(ArgumentError) { RubyUI::Drawer.new(swipe_direction: :bottom) }
    assert_raises(ArgumentError) { RubyUI::Drawer.new(modal: :sometimes) }
  end
end
