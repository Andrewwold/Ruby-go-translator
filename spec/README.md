# RSpec Test Suite

This directory contains RSpec tests for the Ruby Code Translator application.

## Running Tests

### Run all tests
```bash
bundle exec rspec
```

### Run specific test file
```bash
bundle exec rspec spec/services/translation_service_spec.rb
```

### Run specific test
```bash
bundle exec rspec spec/services/translation_service_spec.rb:10
```

### Run with documentation format
```bash
bundle exec rspec --format documentation
```

### Run with coverage
```bash
COVERAGE=true bundle exec rspec
```

## Test Structure

- `spec/services/` - Service layer tests
  - `translation_service_spec.rb` - Main translation service tests

- `spec/controllers/` - Controller tests (to be added)
- `spec/requests/` - Request/integration tests (to be added)
- `spec/support/` - Shared test helpers and configuration

## Writing Tests

### Service Tests

```ruby
require 'rails_helper'

RSpec.describe MyService, type: :service do
  describe '#method_name' do
    it 'does something' do
      result = MyService.new.method_name
      expect(result).to eq(expected_value)
    end
  end
end
```

### Controller Tests

```ruby
require 'rails_helper'

RSpec.describe MyController, type: :controller do
  describe 'GET #index' do
    it 'returns success' do
      get :index
      expect(response).to have_http_status(:success)
    end
  end
end
```

### Request Tests

```ruby
require 'rails_helper'

RSpec.describe 'My API', type: :request do
  describe 'POST /endpoint' do
    it 'creates a resource' do
      post '/endpoint', params: { key: 'value' }
      expect(response).to have_http_status(:created)
    end
  end
end
```

## Configuration

- `.rspec` - RSpec configuration file
- `spec/spec_helper.rb` - General RSpec configuration
- `spec/rails_helper.rb` - Rails-specific RSpec configuration

## Test Coverage

SimpleCov is configured to track test coverage. Set `COVERAGE=true` when running tests to generate a coverage report.

Coverage reports are generated in `coverage/` directory.

## Best Practices

1. Use descriptive test names
2. Follow the AAA pattern (Arrange, Act, Assert)
3. Keep tests isolated and independent
4. Use `let` and `let!` for test data
5. Use `before` and `after` hooks sparingly
6. Test both positive and negative cases
7. Test edge cases (nil, empty, invalid input)
