# frozen_string_literal: true

require 'spec_helper'

describe PrettyDate do
  before do
    now = Time.new(2016, 5, 13, 12, 0, 0)
    allow(Time).to receive(:now).and_return now
  end

  def ago(seconds)
    Time.now - seconds
  end

  it 'describes the current moment as "just now"' do
    expect(ago(0).to_pretty).to eq 'just now'
  end

  it 'describes one second ago in the singular' do
    expect(ago(1).to_pretty).to eq 'a second ago'
  end

  it 'describes several seconds ago in the plural' do
    expect(ago(30).to_pretty).to eq '30 seconds ago'
  end

  it 'describes one minute ago' do
    expect(ago(90).to_pretty).to eq 'a minute ago'
  end

  it 'describes several minutes ago' do
    expect(ago(600).to_pretty).to eq '10 minutes ago'
  end

  it 'describes one hour ago' do
    expect(ago(3600).to_pretty).to eq 'an hour ago'
  end

  it 'describes several hours ago' do
    expect(ago(3600 * 5).to_pretty).to eq '5 hours ago'
  end

  it 'describes one day ago' do
    expect(ago(86_400).to_pretty).to eq 'a day ago'
  end

  it 'describes several days ago' do
    expect(ago(86_400 * 3).to_pretty).to eq '3 days ago'
  end

  it 'describes one week ago' do
    expect(ago(86_400 * 7).to_pretty).to eq 'a week ago'
  end

  it 'describes several weeks ago' do
    expect(ago(86_400 * 21).to_pretty).to eq '3 weeks ago'
  end

  it 'falls back to an absolute date beyond the range it describes relatively' do
    time = ago(86_400 * 365)
    expect(time.to_pretty).to eq time.strftime('%d %b %Y')
  end
end
