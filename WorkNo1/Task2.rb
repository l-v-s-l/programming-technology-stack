def play_game
  secret_number = rand(1..100).to_i # nil.to_i => 0
  attempts = 0

  puts "I've picked a number between 1 and 100. Try to guess it :)"

  loop do
    print "What number do you think it is? Your guess: "

    guess = gets

    if guess.nil?
      puts
      break
    end

    guess = Integer(guess.strip, 10, exception: false)

    if guess.nil?
      puts "I asked for a number, not gibberish!"
      next
    end

    unless guess.between?(1, 100)
      puts "I asked for a number between 1 and 100!"
      next
    end

    attempts += 1

    if guess < secret_number
      puts "Incorrect, this number is lower than the one I have in mind :("
    elsif guess > secret_number
      puts "Incorrect, this number is higher than the one I have in mind :("
    else
      puts "Wow, you guessed it! You spent #{attempts} attempt(s) on it."
      break
    end
  end
end

play_game
