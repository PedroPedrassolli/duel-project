module GameData
  class CardPictures
    SCREEN = "-VG-info."
    ENGLISH = /-(?:EN|NA|AE)-/
    CROP = "5 4 108 154"

    def initialize(client)
      @client = client
    end

    def lines(cards)
      printed = @client.images_by_title(cards.select { |card| card[:kind] == "yugipedia" }.map { |card| card[:name] })
      screens = @client.images_by_revision(cards.reject { |card| card[:kind] == "epoca" }.map { |card| card[:source] })
      eras = era_prints(cards.select { |card| card[:kind] == "epoca" })
      cards.filter_map do |card|
        next line(card[:code], eras[card[:name]]) if card[:kind] == "epoca"

        url = printed[card[:name]]
        next line(card[:code], url) if url&.match?(ENGLISH) && !url.include?(SCREEN)

        line(card[:code], screens[card[:source]], CROP)
      end
    end

    private

    def line(code, url, crop = nil) = url && [ code, url, crop ].compact.join("\t")

    def era_prints(cards)
      pages = @client.pages_by_revision(cards.map { |card| card[:errata] })
      files = cards.to_h do |card|
        set = era_set(pages[card[:errata]], card[:text])
        [ card[:name], set && print_of(@client.gallery_files(card[:name]), set) ]
      end
      urls = @client.file_urls(files.values.compact)
      files.transform_values { |file| urls[file] }
    end

    def era_set(page, text)
      version = page && Wikitext.errata_versions(page.text).find { |errata| errata[:texto] == text }
      code = version && Wikitext.links(version[:legenda]).find { |title| title.match?(EraText::SET_CODE) }
      code&.split("-")&.first
    end

    def print_of(files, set)
      prints = files.select { |file| file.include?("-#{set}-") }
      prints.find { |file| file.match?(ENGLISH) } || prints.first
    end
  end
end
