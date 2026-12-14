class CreateCharacterUnlocks < ActiveRecord::Migration[8.1]
  PREVIOUS_ORDER = %w[chumley syrus blair alexis chazz bastion zane crowler jesse aster jaden joey kaiba yugi].freeze

  def up
    create_table :character_unlocks do |t|
      t.references :user, null: false, foreign_key: true, index: false
      t.string :character, null: false
      t.datetime :created_at, null: false
    end
    add_index :character_unlocks, %i[user_id character], unique: true
    CharacterUnlock.reset_column_information
    Characters::Unlocks.keep(PREVIOUS_ORDER)
  end

  def down
    drop_table :character_unlocks
  end
end
