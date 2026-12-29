class StartEraTournaments < ActiveRecord::Migration[8.1]
  FIRST_ERAS = %w[dm gx].freeze
  TOURNAMENTS = {
    "dm" => %w[reino_dos_duelistas batalha_da_cidade grande_campeonato_kaibacorp],
    "gx" => %w[torneio_slifer_red torneio_ra_yellow torneio_obelisk_blue],
    "5ds" => %w[copa_da_fortuna eliminatorias_do_grande_premio final_do_grande_premio],
    "zexal" => %w[eliminatorias_do_carnaval semifinais_do_carnaval final_do_carnaval],
    "arcv" => %w[campeonato_de_maiami batalha_real_de_maiami copa_da_amizade]
  }.freeze

  def up
    keep_open_packs
    count_wins
  end

  def keep_open_packs
    User.find_each do |user|
      shop = Shop::Availability.for(user, day: nil)
      percent = first_eras_percent(user)
      open = Pack.all.select { |pack| shop.of(pack)[:available] || shop.call(before(pack.availability, percent))[:available] }
      user.update_columns(kept_pack_ids: user.kept_pack_ids | open.pluck(:id))
    end
  end

  def count_wins
    PlayerRecord.find_each do |record|
      TOURNAMENTS.each do |era, missions|
        wins = FIRST_ERAS.include?(era) ? record.mission_wins : character_wins(record, era)
        record.update_columns(mission_counts: record.mission_counts.merge(missions.index_with(wins)))
        missions.zip([ 5, 10, FIRST_ERAS.include?(era) ? 20 : 15 ]) do |mission, target|
          MissionCompletion.find_or_create_by!(user_id: record.user_id, mission:, period: "once") if wins >= target
        end
      end
    end
  end

  private

  def first_eras_percent(user)
    cards = Card.where(era: FIRST_ERAS)
    cards.where(id: user.collection_cards.select(:card_id)).count * 100.0 / [ cards.count, 1 ].max
  end

  def before(rule, percent)
    case rule["regra"]
    when "qualquer" then rule.merge("regras" => rule["regras"].map { |each| before(each, percent) })
    when "porcentagem_do_total" then percent >= rule["porcentagem"] ? { "regra" => "sempre" } : { "regra" => "nivel", "nivel" => 100 }
    else rule
    end
  end

  def character_wins(record, era)
    CharacterWin.where(user_id: record.user_id, character: Characters::Roster.trail(era).map(&:id)).sum(:wins)
  end
end
