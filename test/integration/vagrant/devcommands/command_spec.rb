# frozen_string_literal: true

require_relative '../../../spec_helper'

describe VagrantPlugins::DevCommands::Command do
  include_context 'commandfile_cwd'

  describe 'without a Commandfile' do
    it 'displays warning and usage information' do
      cwd('integration/fixtures/missing-commandfile')

      env = cwd_env

      described_class.new([], env).execute
      expect(env.ui.messages[0][:message]).to match(/missing.+Commandfile/i)
      expect(env.ui.messages[2][:message]).to match(/README\.md/i)
    end
  end

  describe 'with an empty Commandfile' do
    it 'displays help' do
      cwd('integration/fixtures/empty-commandfile')

      allow(Dir).to receive(:home).and_return(
        File.expand_path('../../fixtures/home_empty', File.dirname(__FILE__))
      )

      env = cwd_env

      described_class.new([], env).execute
      expect(env.ui.messages[0][:message]).to match(/no commands/i)
    end
  end

  describe 'with a Commandfile' do
    let(:env) do
      cwd('integration/fixtures/simple-commandfile')
      cwd_env
    end

    it 'displays help' do
      cwd('integration/fixtures/simple-commandfile')

      env = cwd_env

      described_class.new([], env).execute
      expect(
        env.ui.messages.map { |m| m[:message] }.join("\n")
      ).to match(/usage.+vagrant run.+available.+bar.+foo/im)
    end
  end

  describe 'with a global Commandfile' do
    let(:env) do
      cwd('integration/fixtures/simple-commandfile')
      cwd_env
    end

    it 'displays global commands' do
      allow(Dir).to receive(:home).and_return(
        File.expand_path('../../fixtures/home_notempty', File.dirname(__FILE__))
      )

      described_class.new([], env).execute
      expect(
        env.ui.messages.map { |m| m[:message] }.join("\n")
      ).to match(/global_command/im)
    end

    it 'prefers local over global commands' do
      allow(Dir).to receive(:home).and_return(
        File.expand_path('../../fixtures/home_notempty', File.dirname(__FILE__))
      )

      described_class.new([], env).execute
      expect(
        env.ui.messages.map { |m| m[:message] }.join("\n")
      ).not_to match(/should not appear/im)
    end
  end

  describe 'with an invalid command' do
    let(:env) do
      cwd('integration/fixtures/simple-commandfile')
      cwd_env
    end

    it 'displays message' do
      described_class.new(['xxx'], env).execute
      expect(env.ui.messages[0][:message]).to match(/invalid command/i)
    end

    it 'suggests an alternative' do
      described_class.new(['duane'], env).execute
      expect(env.ui.messages[3][:message]).to match(/dwayne/i)
    end
  end

  describe 'with an empty Commandfile but internal command' do
    it 'allows running the command' do
      cwd('integration/fixtures/empty-commandfile')

      env = cwd_env

      described_class.new(['version'], env).execute
      expect(
        env.ui.messages.map { |m| m[:message] }.join("\n")
      ).not_to match(/no commands/i)
    end
  end

  describe 'with missing command parameters' do
    let(:env) do
      cwd('integration/fixtures/parameters')
      cwd_env
    end

    it 'displays an error' do
      described_class.new(['paramecho'], env).execute
      expect(
        env.ui.messages[0][:message]
      ).to match(/paramecho.+missing.+what/i)
    end

    it 'displays command usage help' do
      described_class.new(['paramecho'], env).execute
      expect(
        env.ui.messages[2][:message]
      ).to match(/vagrant run.+paramecho/i)
    end
  end

  describe 'with invalid command parameters' do
    let(:env) do
      cwd('integration/fixtures/parameters')
      cwd_env
    end

    it 'displays an error' do
      described_class.new(['paramecho', '--will=raise'], env).execute
      expect(
        env.ui.messages[0][:message]
      ).to match(/paramecho.+invalid.+--will/i)
    end

    it 'displays command usage help' do
      described_class.new(['paramecho', '--will=raise'], env).execute
      expect(
        env.ui.messages[2][:message]
      ).to match(/vagrant run.+paramecho/i)
    end
  end

  describe 'with command parameters values not allowed' do
    let(:env) do
      cwd('integration/fixtures/parameters')
      cwd_env
    end

    it 'displays an error' do
      described_class.new(['limitecho', '--what=raise'], env).execute
      expect(
        env.ui.messages[0][:message]
      ).to match(/limitecho.+not allowed.+--what/i)
    end

    it 'displays command usage help' do
      described_class.new(['limitecho', '--what=raise'], env).execute
      expect(
        env.ui.messages[2][:message]
      ).to match(/vagrant run.+limitecho/i)
    end
  end

  describe 'with commands named like a machine' do
    let(:env) do
      cwd('integration/fixtures/machine-name-clash')
      cwd_env
    end

    let(:runs) { [] }
    let(:vm) { instance_double(Vagrant::Machine) }

    before do
      machines = env.machine_names.map do |name|
        instance_double(Vagrant::MachineIndex::Entry, name: name.to_s)
      end

      allow(env).to receive(:machine_index).and_return(machines)
    end

    def run(*argv)
      command = described_class.new(argv, env)

      allow(command).to receive(:proxy_with_target_vms) do |machine, &block|
        allow(vm).to receive(:action) do |_name, opts|
          runs << "#{machine}: #{opts[:ssh_run_command]}"
          {}
        end

        block.call(vm)
      end

      command.execute
    end

    it 'runs the command if no other command follows' do
      run('deploy')
      run('deploy', 'status')
      run('deploy', '--some=value')

      expect(runs).to eq(['web: deploy', 'web: deploy status', 'web: deploy --some=value'])
    end

    it 'uses the name as the machine if a command follows' do
      run('deploy', 'uptime')
      run('deploy', 'deploy', 'status')
      run('db', 'deploy', 'status')

      expect(runs).to eq(['deploy: uptime', 'deploy: deploy status', 'db: deploy status'])
    end

    it 'uses the name as the machine if there is no configured one' do
      run('db')
      run('db', 'status')

      expect(runs).to eq(['db: db'])
      expect(env.ui.messages[0][:message]).to match(/invalid command "status"/i)
    end

    it 'runs the command in a single machine environment' do
      allow(env).to receive(:machine_names).and_return([:default])

      run('db')
      run('db', 'status')

      expect(runs).to eq([': db', ': db status'])
    end

    it 'passes all arguments to an aliased command' do
      run('deploy_alias', 'uptime')
      run('deploy', 'deploy_alias', 'uptime')
      run('db_alias', 'status')

      expect(runs).to eq(['web: deploy uptime', 'deploy: deploy uptime', 'db: db status'])
    end

    it 'runs chains on the configured machines' do
      run('release')
      run('release', '--some')

      expect(runs).to eq(['web: deploy --first', 'db: uptime',
                          'web: deploy --some --first', 'db: uptime'])
    end

    it 'returns completion data for the command' do
      run('completion-data', 'deploy', 'status')

      expect(env.ui.messages[0][:message]).to eq('rest')
    end
  end
end
