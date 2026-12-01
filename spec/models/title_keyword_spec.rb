require "rails_helper"

RSpec.describe TitleKeyword, type: :model do
  subject(:title_keyword) { build(:title_keyword) }

  it "has a valid factory" do
    expect(title_keyword).to be_valid
  end

  describe "associations" do
    it { is_expected.to belong_to(:title) }
    it { is_expected.to belong_to(:keyword) }
  end

  describe "columns" do
    it { is_expected.to have_db_index(%i[title_id keyword_id]).unique(true) }
  end

  it "refuses the same keyword twice for a title" do
    existing = create(:title_keyword)
    duplicate = build(:title_keyword, title: existing.title, keyword: existing.keyword)

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:keyword_id]).to be_present
  end
end
