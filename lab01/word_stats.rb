# frozen_string_literal: true

def word_stats(text)
  words = text.scan(/[[:alnum:]]+(?:['’-][[:alnum:]]+)*/)
  puts "Count of words in sentence - #{words.length},"
  puts "Longest word - '#{words.max_by(&:length)}',"
  puts "Count of unique words - #{words.map(&:downcase).uniq.length}."
end

text = gets.chomp
word_stats(text)
