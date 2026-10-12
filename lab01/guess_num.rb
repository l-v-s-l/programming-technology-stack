# frozen_string_literal: true

def play_game
  secret_number = rand(1..100)
  attempts = 0

  puts "I've picked a number between 1 and 100. Try to guess it :)"

  loop do
    guess = fetch_guess
    break if guess == :eof
    next if guess.nil?

    attempts += 1
    return if guessed?(guess, secret_number, attempts)
  end
end

def fetch_guess
  print 'What number do you think it is? Your guess: '
  input = gets
  return :eof if input.nil?

  guess = Integer(input.strip, 10, exception: false)
  return guess if guess&.between?(1, 100)

  puts guess.nil? ? 'I asked for a number, not gibberish!' : 'I asked for a number between 1 and 100!'
  nil
end

def guessed?(guess, secret_number, attempts)
  if guess < secret_number
    puts 'Incorrect, this number is lower than the one I have in mind :('
  elsif guess > secret_number
    puts 'Incorrect, this number is higher than the one I have in mind :('
  else
    puts "Wow, you guessed it! You spent #{attempts} attempt(s) on it."
    true
  end
end

play_game
