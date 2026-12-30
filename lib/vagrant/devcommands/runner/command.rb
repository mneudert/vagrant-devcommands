# frozen_string_literal: true

module VagrantPlugins
  module DevCommands
    module Runner
      # Command runner
      class Command
        def initialize(plugin, argv, env, registry)
          @plugin   = plugin
          @argv     = argv
          @env      = env
          @registry = registry
        end

        # rubocop:disable-next Metrics/MethodLength
        def run(command)
          argv    = run_argv
          machine = run_machine(command)
          script  = run_script(command, argv)

          return 2 unless script

          @plugin.proxy_with_target_vms(machine, single_target: true) do |vm|
            env = vm.action(:ssh_run,
                            ssh_run_command: script,
                            ssh_opts: { extra_args: ['-q'] },
                            tty: command.tty)

            return env[:ssh_run_exit_status] || 0
          end
        end

        private

        def run_argv
          @argv.drop(2)
        end

        def run_machine(cmd)
          machine = @argv[0] || cmd.machine
          machine&.to_s
        end

        def run_script(command, argv)
          command.run_script(argv)
        rescue ArgumentError => e
          script_error(command.name, 'parameter_not_allowed', e.message)
        rescue KeyError => e
          param = e.message.match(/key[<{](.+)[}>]/).captures.first

          script_error(command.name, 'missing_parameter', param)
        rescue OptionParser::InvalidOption => e
          script_error(command.name, 'invalid_parameter', e.args.first)
        end

        def script_error(command, type, detail)
          error = I18n.t("vagrant_devcommands.runner.#{type}", detail: detail)

          raise I18n.t('vagrant_devcommands.runner.script_error',
                       command: command,
                       error: error)
        end
      end
    end
  end
end
