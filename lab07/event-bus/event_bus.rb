# frozen_string_literal: true

# Delivers events to subscribers through filters and middleware
class EventBus
  EMPTY_STATS = { published: 0, successful: 0, errors: 0, rejected: 0 }.freeze

  def initialize
    @subscribers = Hash.new { |hash, event| hash[event] = {} }
    @filters = Hash.new { |hash, event| hash[event] = [] }
    @middlewares = []
    @journal = []
    @last_id = 0
    @error_handler = ->(event, error, id) { warn "#{event}, subscriber #{id}: #{error.message}" }
  end

  def subscribe(event, &block)
    raise ArgumentError, 'a block is required' unless block

    @last_id += 1
    @subscribers[event][@last_id] = block
    @last_id
  end

  def unsubscribe(event, id)
    !@subscribers[event].delete(id).nil?
  end

  def use(middleware)
    @middlewares << middleware
  end

  def add_filter(event, predicate)
    @filters[event] << predicate
  end

  def on_error(&block)
    @error_handler = block if block
  end

  def publish(event, payload)
    @journal << :published
    accepted = @filters[event].all? { |predicate| predicate.call(payload) }
    return true if accepted && run_pipeline(event, payload)

    @journal << :rejected
    false
  end

  def stats
    EMPTY_STATS.merge(@journal.tally)
  end

  private

  def run_pipeline(event, payload)
    delivered = false
    final_handler = lambda do |data|
      delivered = true
      deliver(event, data)
    end
    build_pipeline(final_handler).call(payload)
    delivered
  end

  def build_pipeline(final_handler)
    @middlewares.reverse.reduce(final_handler) do |next_handler, middleware|
      ->(data) { middleware.call(data, next_handler) }
    end
  end

  def deliver(event, payload)
    @subscribers[event].dup.each do |id, handler|
      handler.call(payload)
      @journal << :successful
    rescue StandardError => e
      @journal << :errors
      @error_handler.call(event, e, id)
    end
  end
end

LOGGER = proc do |payload, next_handler|
  puts '  log: order received'
  next_handler.call(payload)
end

ADD_CURRENCY = ->(payload, next_handler) { next_handler.call(payload.merge(currency: 'UAH')) }

SKIP_TEST_ORDERS = lambda do |payload, next_handler|
  next_handler.call(payload) unless payload[:test]
end

POSITIVE_AMOUNT = ->(payload) { payload[:amount].positive? }

def create_rate_limiter(limit)
  count = 0
  ->(_payload) { (count += 1) <= limit }
end

def run
  bus = build_bus
  faulty_id = subscribe_handlers(bus)
  publish_orders(bus, [{ amount: 100 }, { amount: -5 }, { amount: 200, test: true }])
  bus.unsubscribe(:order_created, faulty_id)
  publish_orders(bus, [{ amount: 300 }, { amount: 400 }])
  puts "Stats: #{bus.stats}"
end

def build_bus
  bus = EventBus.new
  [LOGGER, ADD_CURRENCY, SKIP_TEST_ORDERS].each { |middleware| bus.use(middleware) }
  [POSITIVE_AMOUNT, create_rate_limiter(3)].each { |filter| bus.add_filter(:order_created, filter) }
  bus.on_error do |event, error, id|
    puts "  error in #{event}, subscriber #{id}: #{error.message}"
  end
  bus
end

def subscribe_handlers(bus)
  bus.subscribe(:order_created) { |order| puts "  email: #{order[:amount]} #{order[:currency]}" }
  faulty_id = bus.subscribe(:order_created) { |_order| raise 'payment service is unavailable' }
  bus.subscribe(:order_created) { |order| puts "  analytics: #{order[:amount]} #{order[:currency]}" }
  faulty_id
end

def publish_orders(bus, orders)
  orders.each do |order|
    puts "Publishing #{order}"
    puts '  rejected' unless bus.publish(:order_created, order)
  end
end

run
