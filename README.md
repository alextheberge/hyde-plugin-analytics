# Hyde Analytics Plugin

Integrates Google Analytics 4 and Plausible Analytics with your Jekyll static site.

## Features

- 🎯 **Google Analytics 4** integration with automatic gtag.js setup
- 📊 **Plausible Analytics** integration (privacy-focused alternative)
- 📝 **Simple configuration** via commands
- 🚀 **One-command installation** of tracking scripts
- 🧹 **Easy removal** when needed

## Installation

### Via Hyde Marketplace (when published)
```bash
hyde plugins market install hyde.analytics
```

### Manual Installation
```bash
git clone https://github.com/hyde/hyde-analytics.git ~/.hyde/plugins/analytics
```

## Usage

### 1. Configure Analytics Provider

#### For Google Analytics 4:
```bash
hyde plugins run analytics analytics:configure '{
  "provider": "ga4",
  "measurement_id": "G-XXXXXXXXXX"
}'
```

Get your GA4 Measurement ID from [Google Analytics Admin](https://analytics.google.com/analytics/web/#/a{account}w{property}p{view}/admin/streams).

#### For Plausible Analytics:
```bash
hyde plugins run analytics analytics:configure '{
  "provider": "plausible",
  "domain": "example.com"
}'
```

Optional: Use custom Plausible instance:
```bash
hyde plugins run analytics analytics:configure '{
  "provider": "plausible",
  "domain": "example.com",
  "api_url": "https://analytics.yourdomain.com/js/script.js"
}'
```

### 2. Install Tracking Code

```bash
hyde plugins run analytics analytics:install '{
  "repo": "/path/to/your/site"
}'
```

This will:
- Verify your site is a Jekyll site
- Create `_includes/analytics.html`
- Add the tracking script
- Provide instructions for adding to your layout

### 3. Add to Your Layout

Add to your layout file (e.g., `_layouts/default.html`):
{% raw %}
```liquid
{% include analytics.html %}
```
{% endraw %}

Place just before `</head>` or `</body>`.  

### 4. Check Status

```bash
hyde plugins run analytics analytics:status '{}'
```

### 5. Remove Analytics (Optional)

```bash
hyde plugins run analytics analytics:remove '{
  "repo": "/path/to/your/site"
}'
```

## Commands

| Command | Description |
|---------|-------------|
| `analytics:configure` | Configure analytics provider (GA4 or Plausible) |
| `analytics:install` | Install tracking code to site |
| `analytics:status` | Show current configuration |
| `analytics:remove` | Remove tracking code from site |

## Permissions

This plugin requires the following permissions:

- **log**: For debugging and status messages
- **commands**: To register CLI/GUI commands
- **storage**: To persist configuration
- **ui**: To display status and console output
- **site_fs**: To read site config and write tracking files

All permissions are necessary for the plugin's core functionality.

## Configuration

Configuration is stored in the plugin's storage and includes:

- `analytics:provider` - Currently configured provider (ga4 or plausible)
- `analytics:enabled` - Whether analytics is configured
- `analytics:ga4_measurement_id` - GA4 Measurement ID (if using GA4)
- `analytics:plausible_domain` - Site domain (if using Plausible)
- `analytics:plausible_api_url` - Plausible API URL (if using Plausible)

## Examples

### Complete Workflow

```bash
# 1. Configure GA4
hyde plugins run analytics analytics:configure '{
  "provider": "ga4",
  "measurement_id": "G-ABC123XYZ"
}'

# 2. Install to Jekyll site
hyde plugins run analytics analytics:install '{
  "repo": "/Users/me/my-blog"
}'

# 3. Check it worked
hyde plugins run analytics analytics:status '{}'

# 4. Rebuild site
cd /Users/me/my-blog
bundle exec jekyll build
```

### Switch from GA4 to Plausible

```bash
# Remove existing analytics
hyde plugins run analytics analytics:remove '{
  "repo": "/path/to/site"
}'

# Reconfigure with Plausible
hyde plugins run analytics analytics:configure '{
  "provider": "plausible",
  "domain": "example.com"
}'

# Install new tracking
hyde plugins run analytics analytics:install '{
  "repo": "/path/to/site"
}'
```

## Supported Site Types

- ✅ **Jekyll** (3.x, 4.x) - Creates `_includes/analytics.html`

## Privacy Considerations

### Google Analytics 4
- Collects user data, cookies, IP addresses
- Subject to GDPR, CCPA regulations
- Requires cookie consent in some jurisdictions
- Data shared with Google

### Plausible Analytics
- Privacy-focused, no cookies
- GDPR, CCPA compliant by default
- Anonymous data only
- Self-hostable option available

**Recommendation**: Use Plausible for privacy-conscious sites.

## Troubleshooting

### Analytics not showing data

1. **Check tracking code is in place**:
   - Look for {% raw %}`{% include analytics.html %}`{% endraw %} in your layout file

2. **Verify measurement ID/domain**:
```bash
hyde plugins run analytics analytics:status '{}'
```

3. **Check site is rebuilt**:
- Run `jekyll build` after installation
- Clear browser cache
- Wait 24-48 hours for GA4 data to appear

4. **Test in production**:
- Analytics typically disabled on localhost
- Deploy to production URL to test

### Plugin not loading

```bash
# Check plugin status
hyde plugins list | grep analytics

# Check logs
hyde logs | grep analytics

# Enable plugin if disabled
hyde plugins enable analytics
```

### Installation fails

**Error**: "repo path is required"
- **Solution**: Provide full path to site repository

**Error**: "Analytics not configured"
- **Solution**: Run `analytics:configure` first

**Error**: "Failed to create _includes directory"
- **Solution**: Check repository path and write permissions

## Development

### Running Tests

```bash
# Test plugin loads
hyde plugins list | grep analytics

# Test configuration
hyde plugins run analytics analytics:configure '{
  "provider": "ga4",
  "measurement_id": "G-TEST123"
}'

# Test status display
hyde plugins run analytics analytics:status '{}'
```

### Debugging

Enable verbose logging:
```bash
# Check plugin logs
hyde logs | grep '\[analytics\]'
```

## Changelog

### v1.0.0 (2025-10-24)
- Initial release
- Google Analytics 4 support
- Plausible Analytics support
- Jekyll site support
- Automatic tracking code installation

## License

MIT License - see LICENSE file

## Support

- **Issues**: [GitHub Issues](https://github.com/hyde/hyde-analytics/issues)
- **Discussions**: [GitHub Discussions](https://github.com/hyde/hyde/discussions)
- **Documentation**: [Hyde Plugin Docs](https://docs.hydeui.com/plugins)

## Contributing

Contributions welcome! Please read [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines.

## Credits

Created by the Hyde Team with ❤️ for the static site community.