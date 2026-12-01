require "rails_helper"

RSpec.describe TitleGenre, type: :model do
  subject(:title_genre) { build(:title_genre) }

  it "has a valid factory" do
    expect(title_genre).to be_valid
  end

  describe "associations" do
    it { is_expected.to belong_to(:title) }
    it { is_expected.to belong_to(:genre) }
  end

  describe "columns" do
    it { is_expected.to have_db_index(%i[title_id genre_id]).unique(true) }
    it { is_expected.to have_db_index(:genre_id) }
  end

  describe "validations" do
    it { is_expected.to validate_uniqueness_of(:genre_id).scoped_to(:title_id) }
  end
end
