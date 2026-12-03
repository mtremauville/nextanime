require "rails_helper"

RSpec.describe Molecules::KeywordListComponent, type: :component do
  before { render_inline(described_class.new(keywords: [ "Démons", "Humour noir" ])) }

  it "lists one pill per keyword" do
    expect(page).to have_css("li[data-role='keyword']", count: 2)
    expect(page).to have_css("li[data-role='keyword'] .na-tag", text: "Démons")
    expect(page).to have_css("li[data-role='keyword'] .na-tag", text: "Humour noir")
  end

  it "shows nothing without keywords" do
    render_inline(described_class.new(keywords: []))

    expect(page).to have_no_css("ul")
  end
end
