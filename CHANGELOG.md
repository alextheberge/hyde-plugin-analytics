# Changelog

All notable changes to the Hyde Analytics plugin will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2025-10-24

### Added
- Initial release of Hyde Analytics plugin
- Google Analytics 4 integration with automatic gtag.js setup
- Plausible Analytics integration (privacy-focused alternative)
- Automatic site type detection (Jekyll vs Hugo)
- Four core commands:
  - `analytics:configure` - Configure analytics provider (GA4 or Plausible)
  - `analytics:install` - Install tracking code to site
  - `analytics:status` - Show current configuration
  - `analytics:remove` - Remove tracking code from site
- Storage-based configuration persistence
- UI integration with status indicators and console output
- Comprehensive error handling and validation
- Support for custom Plausible API URLs (self-hosted instances)
- Complete README with usage examples and troubleshooting

### Permissions Required
- `log` - For debugging and status messages
- `commands` - To register CLI/GUI commands
- `storage` - To persist configuration
- `ui` - To display status and console output
- `site_fs` - To read site config and write tracking files

### Supported Site Types
- Jekyll 3.x, 4.x
- Hugo 0.80+

### Documentation
- README.md with complete usage guide
- Permission explanations
- Troubleshooting section
- Privacy considerations for GA4 vs Plausible

[1.0.0]: https://github.com/hyde/hyde-analytics/releases/tag/v1.0.0
