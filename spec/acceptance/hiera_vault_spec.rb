# frozen_string_literal: true

require 'spec_helper_acceptance'

describe 'hiera_vault' do
  environment_dir = '/etc/puppetlabs/code/environments/production'

  before(:all) do
    install_vault
    start_vault
  end

  # The function needs these gems in the Ruby of the Puppet agent
  it_behaves_like 'an idempotent resource' do
    let(:manifest) do
      <<~PUPPET
        package { ['vault', 'debouncer']:
          ensure   => installed,
          provider => 'puppet_gem',
        }
      PUPPET
    end
  end

  context 'with a Hiera hierarchy using hiera_vault' do
    before(:all) do
      vault('kv put -mount=secret common/db_password value=s3cr3t')

      create_remote_file(hosts.first, "#{environment_dir}/hiera.yaml", <<~YAML)
        ---
        version: 5
        hierarchy:
          - name: Vault
            lookup_key: hiera_vault
            options:
              address: #{VaultHelper::ADDRESS}
              token: #{VaultHelper::TOKEN}
              default_field: value
              default_field_behavior: only
              mounts:
                secret:
                  - common
      YAML
    end

    it_behaves_like 'an idempotent resource' do
      let(:manifest) do
        <<~PUPPET
          file { '/tmp/db_password':
            content => lookup('db_password'),
          }
        PUPPET
      end
    end

    describe file('/tmp/db_password') do
      its(:content) { is_expected.to eq 's3cr3t' }
    end
  end
end
