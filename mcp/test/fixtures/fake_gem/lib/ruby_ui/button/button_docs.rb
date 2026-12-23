class Views::Docs::Button
  def view_template
    render Docs::Header.new(title: "Button", description: "A clickable button.")

    Heading(level: 2) { "Usage" }

    Text { "Use it for actions." }

    Text { "Pass variant: \"primary\" for the main one." }

    Text do
      plain "Read the "
      InlineLink(href: "https://example.org/buttons", target: "_blank") { "button guide" }
      plain " for \"primary\" and "
      InlineCode { "variant" }
      plain "."
    end

    Text do
      plain "Set "
      code(class: "font-mono") { "type" }
      plain " on the button."
    end

    Text do
      plain "Unsupported paragraph: "
      if button_label
        Text { "Nested label" }
      end
      P { "Nested paragraph" }
    end

    Text do
      plain "Read #{button_label}"
    end

    Text do
      plain "Run "
      InlineCode { "bin/#{command}" }
    end

    Text do
      InlineLink(href: "https://example.org/#{path}") { "Read more" }
    end

    Text do
      InlineLink(href: "https://example.org") { "Read #{label}" }
    end

    render Docs::VisualCodeExample.new(title: "Example", context: self) do
      <<~RUBY
        Button { "Button" }
      RUBY
    end

    render Docs::VisualCodeExample.new(title: "Primary", context: self) do
      <<~RUBY
        Button(variant: :primary) { "Save \#{name} (\#{count})" }
      RUBY
    end

    Codeblock(<<~RUBY, syntax: :ruby)
      Button(id: "save-\#{record.id}") { "Save" }
    RUBY
  end
end
