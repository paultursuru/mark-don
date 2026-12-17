require 'rails_helper'

RSpec.describe MarkDon::Negotiation do
  def negotiate(accept)
    described_class.new(accept)
  end

  {
    'text/markdown' => true,
    'TEXT/Markdown; charset=utf-8' => true,
    'text/markdown, */*' => true,
    'text/html, text/markdown' => true,
    'text/markdown, text/html' => true,
    'text/markdown;q=0.8, text/html;q=0.5' => true,
    'application/json, text/markdown;q=0.5' => true,
    # A strictly higher q wins, even for a type the client did not name.
    '*/*, text/html;q=0.5' => true,
    'text/html, text/markdown;q=0.5' => false,
    'text/markdown;q=0.5, text/*' => false,
    'text/markdown;q=0' => false,
    'text/markdown;q=0, */*' => false,
    'text/*' => false,
    '*/*' => false,
    'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8' => false,
    'image/png' => false,
    'application/x-text/markdown-like' => false,
    '' => false,
    nil => false,
    ';;, ,q=' => false
  }.each do |accept, expected|
    it "#{expected ? 'picks Markdown' : 'does not pick Markdown'} for #{accept.inspect}" do
      expect(negotiate(accept).markdown?).to be(expected)
    end
  end

  it 'lets the most precise range win over a wildcard' do
    expect(negotiate('text/*;q=0.2, text/html, */*').quality('text/html')).to eq(1.0)
    expect(negotiate('text/*;q=0.2, */*').quality('text/html')).to eq(0.2)
  end

  it 'reads q=0 as refused' do
    expect(negotiate('text/html;q=0, */*').quality('text/html')).to eq(0.0)
  end

  it 'tolerates an unreadable q' do
    expect(negotiate('text/markdown;q=abc').quality('text/markdown')).to eq(1.0)
    expect(negotiate('text/markdown;q=7').quality('text/markdown')).to eq(1.0)
  end
end
