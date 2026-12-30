# frozen_string_literal: true

module VagrantPlugins
  module DevCommands
    module Runner
      # Command alias runner
      class CommandAlias
        UTIL = VagrantPlugins::DevCommands::Util

        def initialize(plugin, argv, env, registry)
          @plugin   = plugin
          @argv     = argv
          @env      = env
          @registry = registry
        end

        def run(command_alias)
          runnable      = runnable_for(command_alias)
          runnable_argv = argv_for(command_alias)

          Command.new(@plugin, runnable_argv, @env, @registry).run(runnable)
        end

        private

        def argv_for(command_alias)
          argv      = @argv.dup
          argv[0] ||= machine_for(command_alias)

          return argv unless command_alias.argv.is_a?(Array)

          argv + command_alias.argv
        end

        def machine_for(command_alias)
          return command_alias.machine if command_alias.machine

          UTIL.argv_with_machine([command_alias.command], @env, @registry)[0]
        end

        def runnable_for(command_alias)
          @registry.commands[command_alias.command]
        end
      end
    end
  end
end
