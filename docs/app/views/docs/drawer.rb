# frozen_string_literal: true

class Views::Docs::Drawer < Views::Base
  def view_template
    component = "Drawer"

    div(class: "max-w-2xl mx-auto w-full py-10 space-y-10") do
      render Docs::Header.new(title: "Drawer", description: "A panel that slides in from any edge of the screen and can be swiped away, with optional snap points and nesting.")

      Heading(level: 2) { "Usage" }

      render Docs::VisualCodeExample.new(title: "Example", description: "A drawer comes up from the bottom and is as tall as its content. Swipe it down, click outside or press Esc to close it.", context: self) do
        <<~RUBY
          Drawer do
            DrawerTrigger do
              Button(variant: :outline) { "Open Drawer" }
            end
            DrawerContent do
              DrawerHeader do
                DrawerTitle { "Edit profile" }
                DrawerDescription { "Make changes to your profile here. Click save when you're done." }
              end
              DrawerMiddle(class: "grid gap-6") do
                div(class: "grid gap-3") do
                  FormFieldLabel(for: "drawer-demo-name") { "Name" }
                  Input(id: "drawer-demo-name", value: "Joel Drapper")
                end
                div(class: "grid gap-3") do
                  FormFieldLabel(for: "drawer-demo-email") { "Email" }
                  Input(id: "drawer-demo-email", value: "joel@drapper.me")
                end
              end
              DrawerFooter do
                Button { "Save changes" }
                DrawerClose do
                  Button(variant: :outline) { "Cancel" }
                end
              end
            end
          end
        RUBY
      end

      render Docs::VisualCodeExample.new(title: "Position", description: "swipe_direction is the way the drawer is swiped to close, so it also sets the edge it comes from: :down (default), :up, :left or :right.", context: self) do
        <<~RUBY
          div(class: "flex flex-wrap gap-2") do
            [:up, :right, :down, :left].each do |direction|
              Drawer(swipe_direction: direction) do
                DrawerTrigger do
                  Button(variant: :outline, class: "capitalize") { direction.to_s }
                end
                DrawerContent do
                  DrawerHeader do
                    DrawerTitle { "Move Goal" }
                    DrawerDescription { "Set your daily activity goal." }
                  end
                  DrawerMiddle do
                    div(class: "h-full min-h-40 rounded-2xl bg-muted")
                  end
                  DrawerFooter do
                    DrawerClose do
                      Button { "Close" }
                    end
                  end
                end
              end
            end
          end
        RUBY
      end

      render Docs::VisualCodeExample.new(title: "Swipe handle", description: "show_swipe_handle: true adds a handle. A finger can swipe from anywhere on the drawer; a mouse drags the handle, so text stays selectable.", context: self) do
        <<~RUBY
          Drawer(show_swipe_handle: true) do
            DrawerTrigger do
              Button(variant: :outline) { "Open Drawer" }
            end
            DrawerContent do
              DrawerHeader do
                DrawerTitle { "Drawer" }
                DrawerDescription { "Drawer with a swipe handle." }
              end
              DrawerMiddle do
                div(class: "h-60 rounded-2xl bg-muted")
              end
              DrawerFooter do
                DrawerClose do
                  Button { "Close" }
                end
              end
            end
          end
        RUBY
      end

      render Docs::VisualCodeExample.new(title: "Snap points", description: "snap_points lists the heights a vertical drawer rests at. Up to 1 is a fraction of the viewport, above 1 is pixels, and strings take px or rem. It opens at the first one, or at default_snap_point.", context: self) do
        <<~RUBY
          Drawer(snap_points: ["24rem", 1], show_swipe_handle: true) do
            DrawerTrigger do
              Button(variant: :outline) { "Open Snap Drawer" }
            end
            DrawerContent do
              DrawerHeader do
                DrawerTitle { "Snap points" }
                DrawerDescription { "Drag the drawer between a compact and a near full-height view." }
              end
              DrawerMiddle do
                Button(variant: :secondary, data: {action: "ruby-ui--drawer#snapTo", ruby_ui__drawer_index_param: 1}) { "Expand" }
              end
              DrawerFooter do
                DrawerClose do
                  Button { "Close" }
                end
              end
            end
          end
        RUBY
      end

      render Docs::VisualCodeExample.new(title: "Nested", description: "Open a drawer from inside another. The first one stays open behind it.", context: self) do
        <<~RUBY
          Drawer(show_swipe_handle: true) do
            DrawerTrigger do
              Button(variant: :outline) { "Open Drawer" }
            end
            DrawerContent do
              DrawerHeader do
                DrawerTitle { "Drawer" }
                DrawerDescription { "Open another drawer from the same direction." }
              end
              DrawerMiddle do
                div(class: "h-60 rounded-2xl bg-muted")
              end
              DrawerFooter do
                Drawer(show_swipe_handle: true) do
                  DrawerTrigger do
                    Button(variant: :outline) { "Open Nested Drawer" }
                  end
                  DrawerContent do
                    DrawerHeader do
                      DrawerTitle { "Nested Drawer" }
                      DrawerDescription { "The first drawer stays open behind this one." }
                    end
                    DrawerMiddle do
                      div(class: "h-40 rounded-2xl bg-muted")
                    end
                    DrawerFooter do
                      DrawerClose do
                        Button(variant: :outline) { "Close" }
                      end
                    end
                  end
                end
              end
            end
          end
        RUBY
      end

      render Docs::VisualCodeExample.new(title: "Non modal", description: "modal: false keeps the page usable while the drawer is open. Add disable_pointer_dismissal: true so a click on the page doesn't close it. modal: :trap_focus keeps only the keyboard focus inside.", context: self) do
        <<~RUBY
          Drawer(modal: false, disable_pointer_dismissal: true, swipe_direction: :right) do
            DrawerTrigger do
              Button(variant: :outline) { "Non Modal" }
            end
            DrawerContent do
              DrawerHeader do
                DrawerTitle { "Non Modal Drawer" }
              end
              DrawerMiddle do
                div(class: "size-full rounded-2xl bg-muted")
              end
              DrawerFooter do
                DrawerClose do
                  Button { "Close" }
                end
              end
            end
          end
        RUBY
      end

      Heading(level: 2) { "Sizes" }
      p(class: "text-muted-foreground text-sm leading-relaxed") { "A vertical drawer is as tall as its content, up to 100dvh - 6rem. A side drawer takes 75% of the width, or 24rem on larger screens. Pass h-*, max-h-*, w-* or max-w-* to DrawerContent to change that, or [--drawer-inset:1rem] to float it away from the edges." }

      Heading(level: 2) { "Styling and events" }
      p(class: "text-muted-foreground text-sm leading-relaxed") { "DrawerContent carries data-swiping during a swipe, data-expanded at the full snap point (1) and data-nested-drawer-open while another drawer is on top, so each state can be styled with a data-* variant. Add data-swipe-ignore to an element that handles its own dragging, such as a map." }
      p(class: "text-muted-foreground text-sm leading-relaxed") { "Drawer fires ruby-ui--drawer:open-change, with open in its detail, and ruby-ui--drawer:snap-point-change, with index and snapPoint." }

      render Components::ComponentSetup::Tabs.new(component_name: component)

      render Docs::ComponentsTable.new(component_files(component))
    end
  end
end
