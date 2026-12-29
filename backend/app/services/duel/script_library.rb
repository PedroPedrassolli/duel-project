module Duel
  class ScriptLibrary
    FOLDERS = [ "", "official", "pre-errata", "unofficial" ].freeze
    FIXES = YAML.safe_load_file(File.join(__dir__, "script_fixes.yml")).freeze

    def self.default
      new(Rails.root.join("vendor/engine/CardScripts"))
    end

    def initialize(root)
      @root = root.to_s
      @contents = {}
      @mutex = Mutex.new
    end

    def read(name)
      key = File.basename(name)
      @mutex.synchronize do
        return @contents[key] if @contents.key?(key)

        @contents[key] = load(key)
      end
    end

    private

    def load(key)
      path = FOLDERS.map { |folder| File.join(@root, folder, key) }.find { |candidate| File.file?(candidate) }
      path && fixed(key, File.binread(path))
    end

    def fixed(key, content)
      fix = FIXES[key]
      return content unless fix
      return content.gsub(fix["troca"], fix["por"]) if fix["troca"]

      content.sub(fix["antes_de"]) { |line| "#{fix["inclui"]} #{line}" }
    end
  end
end
