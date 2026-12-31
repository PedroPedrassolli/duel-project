module Catalog
  class BanlistImport
    FILES = { Banlist::DEFAULT => "banlist.yml", Banlist::VRAINS => "banlist_vrains.yml" }.freeze

    def initialize(directory = Rails.root.join("db/seeds/jogo"))
      @directory = directory
    end

    def call
      Banlist.transaction { FILES.each { |name, file| save(name, DefaultBanlist.new(@directory, file)) } }
    end

    private

    def save(name, list)
      Banlist.upsert({ name:, source_revision: list.source }, unique_by: :name, record_timestamps: true)
      banlist_id = Banlist.find_by!(name:).id
      BanlistEntry.where(banlist_id:).delete_all
      rows = entries(banlist_id, list.statuses)
      BanlistEntry.insert_all!(rows, record_timestamps: true) if rows.any?
    end

    def entries(banlist_id, statuses)
      Card.where(name: statuses.keys).order(:id).pluck(:id, :name).map do |card_id, name|
        { banlist_id:, card_id:, status: Importer::STATUSES.fetch(statuses[name]) }
      end
    end
  end
end
