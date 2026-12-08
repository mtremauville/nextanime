class RemoveGuestProfilesFromTasteProfiles < ActiveRecord::Migration[8.1]
  def up
    guest_profile_ids = "SELECT id FROM taste_profiles WHERE user_id IS NULL"
    execute "DELETE FROM recommendations WHERE taste_profile_id IN (#{guest_profile_ids})"
    execute "DELETE FROM swipes WHERE taste_profile_id IN (#{guest_profile_ids})"
    execute "DELETE FROM taste_profiles WHERE user_id IS NULL"

    remove_index :taste_profiles, :session_token
    remove_index :taste_profiles, :user_id
    remove_column :taste_profiles, :session_token
    change_column_null :taste_profiles, :user_id, false
    add_index :taste_profiles, :user_id, unique: true
  end

  # The guest profiles deleted by +up+ are not restored, only the structure is.
  def down
    remove_index :taste_profiles, :user_id
    change_column_null :taste_profiles, :user_id, true
    add_column :taste_profiles, :session_token, :string
    add_index :taste_profiles, :session_token, unique: true, where: "session_token IS NOT NULL"
    add_index :taste_profiles, :user_id, unique: true, where: "user_id IS NOT NULL"
  end
end
