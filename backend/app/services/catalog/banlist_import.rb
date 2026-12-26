module Catalog
  class BanlistImport
    def initialize(directory = Rails.root.join("db/seeds/jogo"))
      @list = DefaultBanlist.new(directory)
    end

    def call
      Banlist.transaction do
        Banlist.upsert({ name: Importer::DEFAULT_BANLIST, source_revision: @list.source }, unique_by: :name, record_timestamps: true)
        banlist_id = Banlist.find_by!(name: Importer::DEFAULT_BANLIST).id
        BanlistEntry.where(banlist_id:).delete_all
        rows = entries(banlist_id)
        BanlistEntry.insert_all!(rows, record_timestamps: true) if rows.any?
      end
    end

    private

    def entries(banlist_id)
      statuses = @list.statuses
      Card.where(name: statuses.keys).order(:id).pluck(:id, :name).map do |card_id, name|
        { banlist_id:, card_id:, status: Importer::STATUSES.fetch(statuses[name]) }
      end
    end
  end
end
