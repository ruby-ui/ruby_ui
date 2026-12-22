require "yaml"

module ShadcnAudit
  # Registry of intentional RubyUI-vs-shadcn differences.
  class Divergences
    DIMENSIONS = %w[Look HTML Props ARIA Behavior Animation Native].freeze
    REQUIRED = %w[component rubyui shadcn reason].freeze

    DIR = "divergences"
    LEGACY_FILE = "divergences.yml"

    # The registry of an audit/ folder: one file per component in
    # audit/divergences/<folder>.yml. Checkouts from before the split still
    # have the single audit/divergences.yml, so that is the fallback. Both at
    # once means a rebase left the old file behind: its entries would be lost.
    def self.for_audit(audit_dir)
      audit_dir = Pathname.new(audit_dir)
      dir = audit_dir.join(DIR)
      legacy = audit_dir.join(LEGACY_FILE)
      raise ConfigError, "#{LEGACY_FILE} must move into #{DIR}/<folder>.yml (both exist)" if dir.directory? && legacy.exist?

      dir.directory? ? load(dir) : load(legacy)
    end

    # Where a component's entries live, relative to the repo root.
    def self.path_for(folder) = "audit/#{DIR}/#{folder}.yml"

    # A directory of <folder>.yml files, or a single YAML list.
    def self.load(path)
      path = Pathname.new(path)
      unless path.directory?
        entries = path.exist? ? YAML.safe_load_file(path.to_s) || [] : []
        return new(entries, origin: "audit/#{LEGACY_FILE}")
      end

      entries = []
      origins = []
      stray = path.children.reject { |file| file.extname == ".yml" || file.basename.to_s == "README.md" }
      raise ConfigError, "#{DIR}/: only <folder>.yml files belong here (found #{stray.map { |f| f.basename.to_s }.sort.join(", ")})" unless stray.empty?

      path.children.select { |file| file.extname == ".yml" }.sort.each do |file|
        list = YAML.safe_load_file(file.to_s) || []
        raise ConfigError, "#{DIR}/#{file.basename}: must be a list of entries" unless list.is_a?(Array)

        folder = file.basename(".yml").to_s
        list.each do |entry|
          next unless entry.is_a?(Hash) && entry["component"] && entry["component"] != folder

          raise ConfigError, "#{DIR}/#{file.basename}: entry for #{entry["component"].inspect} belongs in #{DIR}/#{entry["component"]}.yml"
        end
        entries.concat(list)
        origins.concat([path_for(folder)] * list.size)
      end
      new(entries, origins: origins)
    end

    # `origin` names the single file every entry came from; `origins` gives
    # one file per entry. Without either, entries cite path_for(component).
    def initialize(entries, origin: nil, origins: nil)
      raise ConfigError, "#{origin || "divergences"} must be a list of entries" unless entries.is_a?(Array)
      @entries = entries
      @origins = origins || ([origin] * entries.size if origin)
      validate!
    end

    # The file that holds a component's entries (what a report cites).
    def source(component)
      index = @entries.index { |e| e.is_a?(Hash) && e["component"] == component.to_s }
      (index && @origins && @origins[index]) || self.class.path_for(component)
    end

    def find(component:, dimension:)
      @entries.find { |e| e["component"] == component.to_s && e["dimension"] == dimension.to_s }
    end

    # Entry whose structured `match` describes exactly this difference.
    # Prose-only entries never match: reading them is the agent's call.
    def match(component:, dimension:, part:, key:, rubyui:, shadcn:)
      @entries.find do |e|
        m = e["match"]
        next false unless m && e["component"] == component.to_s && e["dimension"] == dimension.to_s
        m["part"] == part.to_s && (m["property"] || m["attribute"]) == key.to_s &&
          same?(dimension, m["rubyui"], rubyui) && same?(dimension, m["shadcn"], shadcn)
      end
    end

    def for_component(component)
      @entries.select { |e| e["component"] == component.to_s }
    end

    # Splits the shadcn props a component map leaves without a RubyUI kwarg
    # (`null`) into the ones a Props entry registers through
    # `match: {props: [Part.prop]}` and the ones still missing. A registered
    # prop the map does give a kwarg is a stale entry, so it raises.
    def props_status(component, map_props)
      nulls = (map_props || {}).flat_map do |part, props|
        (props || {}).select { |_, kwarg| kwarg.nil? }.keys.map { |prop| "#{part}.#{prop}" }
      end
      registered = for_component(component)
        .select { |e| e["dimension"] == "Props" && e["match"] }
        .flat_map { |e| e["match"]["props"] }
      stale = registered - nulls
      unless stale.empty?
        raise ConfigError, "#{source(component)}: match props #{stale.join(", ")} are not null in #{ComponentMap.path_for(component)}"
      end

      {"missing_props" => nulls - registered, "intentional_props" => nulls & registered}
    end

    def suggest(component:, dimension:, rubyui:, shadcn:)
      entry = {
        "component" => component,
        "dimension" => dimension,
        "rubyui" => rubyui,
        "shadcn" => shadcn,
        "reason" => "TODO",
        "since" => Time.now.strftime("%Y-%m-%d")
      }
      YAML.dump([entry]).delete_prefix("---\n")
    end

    private

    MATCH_KEYS = {"Look" => "property", "ARIA" => "attribute"}.freeze
    PROP_REF = /\A[A-Z]\w*\.[a-z]\w*\z/

    # Look values are normalized CSS; ARIA values (snapshots, attributes) are exact.
    def same?(dimension, expected, actual)
      return expected.to_s == actual.to_s unless dimension.to_s == "Look"

      Collect::Normalize.value(expected) == Collect::Normalize.value(actual)
    end

    def validate_match!(label, entry)
      m = entry["match"]
      return if m.nil?
      return validate_props_match!(label, m) if entry["dimension"] == "Props"
      raise ConfigError, "#{label}: match is only for Look, ARIA or Props" unless MATCH_KEYS.key?(entry["dimension"])

      key = MATCH_KEYS[entry["dimension"]]
      other = (MATCH_KEYS.values - [key]).first
      raise ConfigError, "#{label}: #{entry["dimension"]} match needs #{key}" if m.is_a?(Hash) && !m.key?(key) && m.key?(other)
      raise ConfigError, "#{label}: #{entry["dimension"]} match must use #{key} only" if m.is_a?(Hash) && m.key?(other)
      complete = m.is_a?(Hash) && %w[part rubyui shadcn].all? { |k| m.key?(k) && !m[k].nil? } && !m[key].to_s.strip.empty?
      raise ConfigError, "#{label}: match needs part, property|attribute, rubyui and shadcn" unless complete
    end

    # Props: {props: [Part.prop, ...]}, the shadcn props this entry covers.
    def validate_props_match!(label, m)
      refs = m["props"] if m.is_a?(Hash) && m.keys == ["props"]
      valid = refs.is_a?(Array) && !refs.empty? && refs.all? { |ref| ref.is_a?(String) && ref.match?(PROP_REF) }
      raise ConfigError, "#{label}: Props match needs props: [Part.prop, ...]" unless valid
    end

    def validate!
      @entries.each_with_index do |entry, i|
        file = (@origins && @origins[i]) || "divergences"
        raise ConfigError, "#{file}: entry ##{i + 1} must be a mapping" unless entry.is_a?(Hash)

        label = "#{file}: #{entry["component"] || "entry ##{i + 1}"} / #{entry["dimension"].inspect}"
        REQUIRED.each do |key|
          raise ConfigError, "#{label}: missing #{key}" if entry[key].to_s.strip.empty?
        end
        raise ConfigError, "#{label}: reason is still TODO" if entry["reason"].to_s.strip.casecmp?("TODO")
        raise ConfigError, "#{label}: unknown dimension (expected one of #{DIMENSIONS.join(" ")})" unless DIMENSIONS.include?(entry["dimension"])
        validate_match!(label, entry)
      end
    end
  end
end
