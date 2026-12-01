require "rails_helper"

RSpec.describe Keyword, type: :model do
  subject(:keyword) { build(:keyword) }

  it "has a valid factory" do
    expect(keyword).to be_valid
  end

  describe "associations" do
    it { is_expected.to have_many(:title_keywords).dependent(:destroy) }
    it { is_expected.to have_many(:titles).through(:title_keywords) }
  end

  describe "columns" do
    it { is_expected.to have_db_column(:tmdb_keyword_id).of_type(:integer).with_options(null: false) }
    it { is_expected.to have_db_column(:name).of_type(:string).with_options(null: false) }
    it { is_expected.to have_db_index(:tmdb_keyword_id).unique(true) }
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:tmdb_keyword_id) }
    it { is_expected.to validate_uniqueness_of(:tmdb_keyword_id) }
    it { is_expected.to validate_presence_of(:name) }
  end
end
