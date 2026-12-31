# frozen_string_literal: true

# Installs HashiCorp Vault from the official release archive and runs it in
# dev mode, so hiera_vault can be tested against a real server.
module VaultHelper
  VERSION = '1.19.5'
  ADDRESS = 'http://127.0.0.1:8200'
  TOKEN = 'acceptance-root-token'

  def install_vault
    apply_manifest('package { ["curl", "unzip"]: ensure => installed }', catch_failures: true)

    arch = shell('uname -m').stdout.strip == 'aarch64' ? 'arm64' : 'amd64'
    url = "https://releases.hashicorp.com/vault/#{VERSION}/vault_#{VERSION}_linux_#{arch}.zip"
    shell("curl -fsSL -o /tmp/vault.zip #{url} && unzip -o /tmp/vault.zip -d /usr/local/bin vault")
  end

  def start_vault
    shell("setsid nohup vault server -dev -dev-root-token-id=#{TOKEN} -dev-listen-address=127.0.0.1:8200 > /var/log/vault.log 2>&1 < /dev/null &")
    shell("for i in $(seq 1 30); do VAULT_ADDR=#{ADDRESS} vault status > /dev/null 2>&1 && exit 0; sleep 1; done; exit 1")
  end

  def vault(command)
    shell("VAULT_ADDR=#{ADDRESS} VAULT_TOKEN=#{TOKEN} vault #{command}")
  end
end

RSpec.configure do |c|
  c.include VaultHelper
end
