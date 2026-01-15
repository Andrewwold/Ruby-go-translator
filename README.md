# Ruby to Go Translator

A Rails application that translates Ruby code to Go language syntax. Users can input Ruby code through a web interface and receive the equivalent Go code.

## Features

- Clean, modern web interface for code translation
- Real-time translation from Ruby to Go
- Copy-to-clipboard functionality for translated code
- Responsive design for desktop and mobile devices

## Getting Started

### Prerequisites

- Ruby (check `.ruby-version` if present)
- Rails 8.0.2+
- Bundler

### Installation

1. Clone the repository
2. Install dependencies:
   ```bash
   bundle install
   ```

3. Set up the database (if needed):
   ```bash
   rails db:create
   rails db:migrate
   ```

4. Start the Rails server:
   ```bash
   rails server
   ```

5. Open your browser and navigate to `http://localhost:3000`

## Project Structure

- **Controllers**: `app/controllers/translations_controller.rb` - Handles translation requests
- **Services**: `app/services/translation_service.rb` - Core translation logic (to be implemented)
- **Views**: `app/views/translations/index.html.erb` - Main translation interface
- **JavaScript**: `app/javascript/controllers/translator_controller.js` - Frontend interaction logic
- **Styles**: `app/assets/stylesheets/application.css` - Application styling

## Key Gems

- **parser** / **syntax_tree**: For parsing Ruby code into AST
- **rouge**: For syntax highlighting
- See `GEM_SUGGESTIONS.md` for detailed gem information

## Implementation Status

The base structure is in place:
- ✅ Frontend interface
- ✅ API endpoint for translations
- ✅ Service class structure
- ⏳ Translation logic (needs implementation)

## Next Steps

1. Implement the core translation logic in `TranslationService`
2. Add AST parsing using `parser` or `syntax_tree`
3. Create mapping rules for Ruby → Go conversions
4. Add syntax highlighting for both input and output
5. Handle edge cases and error scenarios

## Development

Run the test suite:
```bash
rails test
```

Run linters:
```bash
bundle exec rubocop
```

## License

[Add your license here]
