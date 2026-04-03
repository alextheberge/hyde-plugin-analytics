-- hyde.analytics plugin
--
-- Integrates Google Analytics 4 and Plausible Analytics with Jekyll sites
-- Automatically injects tracking scripts into Jekyll includes

hyde.log("info", "[analytics] Initializing Analytics plugin v1.0.0")

-- Standardized response helpers
local function result_ok(command, data, warnings)
    data = data or {}
    if command then data.command = command end
    local payload = { data = data }
    if warnings and #warnings > 0 then payload.warnings = warnings end
    return true, payload
end

local function result_err(command, message)
    local payload = { errors = { message } }
    if command then
        payload.data = { command = command }
    end
    return false, payload
end

-- Validation helpers
local function validate_repo(repo)
    if not repo or type(repo) ~= "string" or #repo == 0 then
        return false, "repo path is required"
    end
    return true
end

local function validate_ga4_id(measurement_id)
    if not measurement_id or type(measurement_id) ~= "string" or #measurement_id == 0 then
        return false, "measurement_id is required for GA4"
    end
    if not measurement_id:match("^G%-[A-Z0-9]+$") then
        return false, "Invalid GA4 measurement ID format. Expected format: G-XXXXXXXXXX (e.g., G-ABC123DEF4)"
    end
    return true
end

local function validate_domain(domain)
    if not domain or type(domain) ~= "string" or #domain == 0 then
        return false, "domain is required for Plausible (e.g., example.com)"
    end
    -- Basic domain validation
    if not domain:match("^[a-zA-Z0-9][a-zA-Z0-9%-%.]*[a-zA-Z0-9]$") then
        return false, "Invalid domain format. Expected format: example.com"
    end
    return true
end

local function validate_url(url)
    if not url or type(url) ~= "string" or #url == 0 then
        return false, "URL is required"
    end
    if not url:match("^https?://") then
        return false, "Invalid URL format. Must start with 'https://' (e.g., https://api.example.com)"
    end
    return true
end

-- Configuration keys
-- Configuration for the analytics plugin is layered. Settings are resolved in the following order of precedence:
-- 1. Command-line JSON payload (highest precedence)
-- 2. `hyde.analytics.json` file in the repository root
-- 3. Key-Value store (used for state, not primary config)
-- 4. Built-in defaults (lowest precedence)
--
-- Supported keys:
-- - `provider` (string): The analytics provider. Either "ga4" or "plausible".
-- - `measurement_id` (string): The GA4 measurement ID (e.g., "G-XXXXXXXXXX"). Required if provider is "ga4".
-- - `domain` (string): The domain for Plausible analytics. Required if provider is "plausible".
-- - `api_url` (string): Optional custom API URL for Plausible. Defaults to "https://plausible.io/js/script.js".
-- - `enabled` (boolean): Whether analytics is enabled.
local CONFIG_PROVIDER = "analytics:provider"
local CONFIG_GA4_ID = "analytics:ga4_measurement_id"
local CONFIG_PLAUSIBLE_DOMAIN = "analytics:plausible_domain"
local CONFIG_PLAUSIBLE_API = "analytics:plausible_api_url"
local CONFIG_ENABLED = "analytics:enabled"

-- Default values
local DEFAULT_PLAUSIBLE_API = "https://plausible.io/js/script.js"

-- Load config from hyde.analytics.json in the repo, if it exists
local function get_repo_config(repo_path)
    if not repo_path or type(repo_path) ~= "string" or #repo_path == 0 then
        return {}
    end

    -- This relies on a hyde.site_read function, which is not guaranteed to exist.
    -- Add a guard to prevent errors if it is missing from the host API.
    if not hyde.site_read then
        hyde.log('warn', '[analytics] hyde.site_read is not available. Cannot read hyde.analytics.json.')
        return {}
    end

    local file_config = {}
    local read_ok, content = hyde.site_read({ repo = repo_path, path = "hyde.analytics.json" })
    if read_ok and content and #content > 0 then
        local config_ok, decoded = pcall(json.decode, content)
        if config_ok and type(decoded) == "table" then
            file_config = decoded
            hyde.log('info', '[analytics] Loaded configuration from hyde.analytics.json')
        else
            hyde.log('warn', '[analytics] Failed to decode hyde.analytics.json')
        end
    end
    return file_config
end

-- Get the current merged configuration from all sources
local function get_current_config(repo_path, payload)
    payload = payload or {}

    -- 1. Start with built-in defaults
    local config = {
        api_url = DEFAULT_PLAUSIBLE_API,
        enabled = false,
    }

    -- 2. Merge with KV store values
    local kv_enabled = hyde.kv_get(CONFIG_ENABLED)
    if kv_enabled ~= "" then config.enabled = (kv_enabled == "true") end
    local kv_provider = hyde.kv_get(CONFIG_PROVIDER)
    if kv_provider ~= "" then config.provider = kv_provider end
    local kv_ga4_id = hyde.kv_get(CONFIG_GA4_ID)
    if kv_ga4_id ~= "" then config.measurement_id = kv_ga4_id end
    local kv_plausible_domain = hyde.kv_get(CONFIG_PLAUSIBLE_DOMAIN)
    if kv_plausible_domain ~= "" then config.domain = kv_plausible_domain end
    local kv_plausible_api = hyde.kv_get(CONFIG_PLAUSIBLE_API)
    if kv_plausible_api ~= "" then config.api_url = kv_plausible_api end

    -- 3. Merge (overwrite) with repo config file
    local repo_config = get_repo_config(repo_path)
    for k, v in pairs(repo_config) do
        config[k] = v
    end

    -- 4. Merge (overwrite) with payload from command
    for k, v in pairs(payload) do
        config[k] = v
    end

    return config
end


function on_load()
    hyde.log("info", "[analytics] Registering commands")

    -- Register commands
    hyde.register_command("analytics:configure")
    hyde.register_command("analytics:install")
    hyde.register_command("analytics:status")
    hyde.register_command("analytics:remove")

    -- Register UI action
    hyde.ui.register_action({
        id = "analytics:configure-action",
        label = "Configure Analytics",
        command = "analytics:configure",
        contexts = { "site" }
    })

    -- Initialize storage with defaults if needed
    if hyde.kv_get(CONFIG_ENABLED) == "" then
        hyde.kv_set(CONFIG_ENABLED, "false")
    end

    hyde.ui.status_set("analytics", "Ready")
    hyde.log("info", "[analytics] Plugin loaded successfully")
end

function on_command(name, json_payload)
    if name == "analytics:configure" then
        return configure_analytics(json_payload)
    elseif name == "analytics:install" then
        return install_analytics(json_payload)
    elseif name == "analytics:status" then
        return show_status(json_payload)
    elseif name == "analytics:remove" then
        return remove_analytics(json_payload)
    end

    return result_err(nil, "Unknown command: " .. name)
end

-- Configure analytics provider and credentials
function configure_analytics(json_payload)
    local ok, payload = pcall(json.decode, json_payload)
    if not ok or not payload then
        return result_err("analytics:configure", "Invalid JSON payload. Provide valid JSON configuration.")
    end

    -- Get merged config from all sources
    local config = get_current_config(payload.repo, payload)

    -- Validate provider
    if not config.provider or type(config.provider) ~= "string" or #config.provider == 0 then
        return result_err("analytics:configure", "provider is required (ga4 or plausible)")
    end

    local provider = config.provider:lower()
    if provider ~= "ga4" and provider ~= "plausible" then
        return result_err("analytics:configure", "provider must be 'ga4' or 'plausible'")
    end

    hyde.ui.console_clear()
    hyde.ui.console_append("Configuring " .. provider .. " analytics...")

    -- Save provider and other settings to KV store
    hyde.kv_set(CONFIG_PROVIDER, provider)

    if provider == "ga4" then
        local valid, err = validate_ga4_id(config.measurement_id)
        if not valid then
            return result_err("analytics:configure", err)
        end

        hyde.kv_set(CONFIG_GA4_ID, config.measurement_id)
        hyde.ui.console_append("✓ Configured Google Analytics 4")
        hyde.ui.console_append("  Measurement ID: " .. config.measurement_id)

    elseif provider == "plausible" then
        local valid, err = validate_domain(config.domain)
        if not valid then
            return result_err("analytics:configure", err)
        end

        hyde.kv_set(CONFIG_PLAUSIBLE_DOMAIN, config.domain)

        local api_url = config.api_url or DEFAULT_PLAUSIBLE_API
        if config.api_url then
            local url_valid, url_err = validate_url(config.api_url)
            if not url_valid then
                return result_err("analytics:configure", "Invalid api_url: " .. url_err)
            end
        end
        hyde.kv_set(CONFIG_PLAUSIBLE_API, api_url)

        hyde.ui.console_append("✓ Configured Plausible Analytics")
        hyde.ui.console_append("  Domain: " .. config.domain)
        hyde.ui.console_append("  API URL: " .. api_url)
    end

    -- Enable analytics
    hyde.kv_set(CONFIG_ENABLED, "true")

    hyde.ui.console_append("")
    hyde.ui.console_append("Next step: Run 'analytics:install' to add tracking to your site")
    hyde.ui.status_set("analytics", "Configured: " .. provider)

    return result_ok("analytics:configure", {
        provider = provider,
        configured = true
    })
end

-- Install analytics tracking code to site
function install_analytics(json_payload)
    local ok, payload = pcall(json.decode, json_payload)
    if not ok or not payload then
        return result_err("analytics:install", "Invalid JSON payload. Provide valid JSON with 'repo' field.")
    end

    local valid, err = validate_repo(payload.repo)
    if not valid then
        return result_err("analytics:install", err)
    end

    -- Get merged config
    local config = get_current_config(payload.repo, payload)

    if not config.enabled then
        return result_err("analytics:install", "Analytics not configured. Run 'analytics:configure' first to set up your analytics provider.")
    end

    if not config.provider or #config.provider == 0 then
        return result_err("analytics:install", "No analytics provider configured. Run 'analytics:configure' first.")
    end

    hyde.ui.console_clear()
    hyde.ui.console_append("Installing " .. config.provider .. " analytics...")
    hyde.ui.status_set("analytics", "Installing...")

    local is_jekyll = hyde.site_exists({
        repo = payload.repo,
        path = "_config.yml"
    })

    if not is_jekyll then
        hyde.ui.status_set("analytics", "Error")
        return result_err("analytics:install", "Not a Jekyll site. Missing _config.yml file in repository root.")
    end

    hyde.ui.console_append("Detected Jekyll site")

    local script = ""
    if config.provider == "ga4" then
        if not config.measurement_id or #config.measurement_id == 0 then
            hyde.ui.status_set("analytics", "Error")
            return result_err("analytics:install", "GA4 measurement ID not found. Run 'analytics:configure' first.")
        end
        script = generate_ga4_script(config.measurement_id)
    elseif config.provider == "plausible" then
        if not config.domain or #config.domain == 0 then
            hyde.ui.status_set("analytics", "Error")
            return result_err("analytics:install", "Plausible domain not found. Run 'analytics:configure' first.")
        end
        script = generate_plausible_script(config.domain, config.api_url)
    end

    if not script or #script == 0 then
        hyde.ui.status_set("analytics", "Error")
        return result_err("analytics:install", "Failed to generate tracking script for provider: " .. config.provider)
    end

    local success, error_msg = install_jekyll(payload.repo, script, config.provider)

    if not success then
        hyde.ui.status_set("analytics", "Error")
        return result_err("analytics:install", error_msg or "Failed to install analytics tracking")
    end

    hyde.ui.console_append("✓ Analytics tracking installed successfully")
    hyde.ui.console_append("")
    hyde.ui.console_append("The tracking script has been added to your site.")
    hyde.ui.console_append("Rebuild your site to see the changes.")

    hyde.ui.status_set("analytics", "Installed: " .. config.provider)

    return result_ok("analytics:install", {
        provider = config.provider,
        site_type = "jekyll",
        installed = true
    })
end

-- Show current analytics status
function show_status(json_payload)
    local ok, payload = pcall(json.decode, json_payload)
    if not ok then payload = {} end -- Allow empty payload

    local config = get_current_config(payload.repo, payload)

    hyde.ui.console_clear()
    hyde.ui.console_append("=== Analytics Status ===")
    hyde.ui.console_append("")

    if not config.enabled then
        hyde.ui.console_append("Status: Not configured")
        hyde.ui.console_append("")
        hyde.ui.console_append("Run 'analytics:configure' to set up analytics")
        return result_ok("analytics:status", { configured = false })
    end

    local provider = config.provider or "N/A"
    hyde.ui.console_append("Status: Configured")
    hyde.ui.console_append("Provider: " .. provider)
    hyde.ui.console_append("")

    if provider == "ga4" then
        hyde.ui.console_append("Google Analytics 4:")
        hyde.ui.console_append("  Measurement ID: " .. (config.measurement_id or "Not set"))
    elseif provider == "plausible" then
        hyde.ui.console_append("Plausible Analytics:")
        hyde.ui.console_append("  Domain: " .. (config.domain or "Not set"))
        hyde.ui.console_append("  API URL: " .. (config.api_url or "Not set"))
    end

    return result_ok("analytics:status", {
        configured = true,
        enabled = config.enabled,
        provider = provider
    })
end

-- Remove analytics tracking from site
function remove_analytics(json_payload)
    local ok, data = pcall(json.decode, json_payload)
    if not ok or not data then
        return result_err("analytics:remove", "Invalid JSON payload. Provide valid JSON with 'repo' field.")
    end

    local valid, err = validate_repo(data.repo)
    if not valid then
        return result_err("analytics:remove", err)
    end

    hyde.ui.console_clear()
    hyde.ui.console_append("Removing analytics tracking...")

    local success, error_msg = remove_jekyll(data.repo)

    if not success then
        return result_err("analytics:remove", error_msg or "Failed to remove analytics tracking")
    end

    -- Note: This does not reset the KV store config, only removes the file from the site
    hyde.ui.console_append("✓ Analytics tracking file removed")
    hyde.ui.status_set("analytics", "Ready")

    return result_ok("analytics:remove", { removed = true })
end

-- Generate Google Analytics 4 tracking script
function generate_ga4_script(measurement_id)
    if not measurement_id or type(measurement_id) ~= "string" or #measurement_id == 0 then
        return ""
    end
    return [[
<!-- Google Analytics 4 -->
<script async src="https://www.googletagmanager.com/gtag/js?id=]] .. measurement_id .. [["></script>
<script>
  window.dataLayer = window.dataLayer || [];
  function gtag(){dataLayer.push(arguments);}
  gtag('js', new Date());
  gtag('config', ']] .. measurement_id .. [[');
</script>
]]
end

-- Generate Plausible Analytics tracking script
function generate_plausible_script(domain, api_url)
    if not domain or type(domain) ~= "string" or #domain == 0 then
        return ""
    end
    if not api_url or type(api_url) ~= "string" or #api_url == 0 then
        api_url = DEFAULT_PLAUSIBLE_API
    end
    return [[
<!-- Plausible Analytics -->
<script defer data-domain="]] .. domain .. [[" src="]] .. api_url .. [["></script>
]]
end

-- Install analytics to Jekyll site
function install_jekyll(repo, script, provider)
    if not repo or type(repo) ~= "string" or #repo == 0 then
        return false, "Invalid repo parameter"
    end
    if not script or type(script) ~= "string" or #script == 0 then
        return false, "Invalid script parameter"
    end

    -- Create _includes directory if it doesn't exist
    local includes_dir = "_includes"
    local dir_exists = hyde.site_exists({
        repo = repo,
        path = includes_dir
    })

    if not dir_exists then
        local ok, err = hyde.site_mkdir({
            repo = repo,
            path = includes_dir
        })
        if not ok then
            return false, "Failed to create _includes directory: " .. (err or "unknown error")
        end
    end

    -- Write analytics include file
    local include_file = "_includes/analytics.html"
    local ok, err = hyde.site_write({
        repo = repo,
        path = include_file,
        content = script
    })

    if not ok then
        return false, "Failed to write analytics include: " .. (err or "unknown error")
    end

    hyde.ui.console_append("✓ Created " .. include_file)
    hyde.ui.console_append("")
    hyde.ui.console_append("Add this to your layout file (e.g., _layouts/default.html):")
    hyde.ui.console_append("  {% include analytics.html %}")
    hyde.ui.console_append("")
    hyde.ui.console_append("Place it just before </head> or </body>")

    return true, nil
end

-- Remove analytics from Jekyll site
function remove_jekyll(repo)
    if not repo or type(repo) ~= "string" or #repo == 0 then
        return false, "Invalid repo parameter"
    end

    local include_file = "_includes/analytics.html"
    local exists = hyde.site_exists({
        repo = repo,
        path = include_file
    })

    if not exists then
        return true, nil  -- Already removed
    end

    local ok, err = hyde.site_remove({
        repo = repo,
        path = include_file
    })

    if not ok then
        return false, "Failed to remove analytics include: " .. (err or "unknown error")
    end

    hyde.ui.console_append("✓ Removed " .. include_file)
    hyde.ui.console_append("")
    hyde.ui.console_append("Don't forget to remove the {% include analytics.html %} tag from your layout")

    return true, nil
end

function on_unload()
    hyde.ui.status_clear("analytics")
    hyde.log("info", "[analytics] Plugin unloading")
end
