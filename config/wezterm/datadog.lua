local wezterm = require 'wezterm'

local module = {}

-- One unix domain per Datadog workspace
--  - Discovered from ~/.ssh/workspaces/ (`workspaces` updates the file).
--  - Connection goes through OpenSSH
--      - Support for resume-if-paused, agent and deamon socket forwarding
--      - This is a workaround wezterm ssh domains: They use libssh which doesn't support some
--        options used by the workspaces tool
-- IMPORTANT: Requires wezterm installed on the workspace with same version as locally.
--
-- Usage: wezterm connect ws:<name>
function module.workspace_domains()
  local domains = {}
  for host in pairs(wezterm.enumerate_ssh_hosts()) do
    local name = host:match '^workspace%-(.+)$'
    if name then
      table.insert(domains, {
        name = 'ws:' .. name,
        proxy_command = { 'ssh', '-T', host, 'wezterm', 'cli', 'proxy' },
      })
    end
  end
  table.sort(domains, function(a, b) return a.name < b.name end)
  return domains
end

function module.setup_domains(config)
  config.unix_domains = module.workspace_domains()
end

return module
