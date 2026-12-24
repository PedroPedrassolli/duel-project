require "yaml"
require_relative "pictures"

module GameData
  module Tokens
    module_function

    def rows(seeds) = YAML.safe_load_file(File.join(seeds, "fichas.yml"))

    def image_source(rows, code, original = code)
      rows.values_at(code, original).compact.filter_map { |token| picture(token) }.first || code
    end

    def picture(token) = token["imagem"] || token["arte"]

    def pictures(seeds)
      rows(seeds).values.filter_map { |token| picture(token) }.uniq.map { |source| [ Pictures.code(source), Pictures.url(source) ] }
    end

    def redrawn(seeds) = rows(seeds).filter_map { |code, token| code if picture(token) }

    def drawings(seeds)
      rows(seeds).values.select { |token| token["arte"] }.map { |token| [ Pictures.code(token["arte"]), token["nome"], token["texto"] ] }
    end
  end
end
