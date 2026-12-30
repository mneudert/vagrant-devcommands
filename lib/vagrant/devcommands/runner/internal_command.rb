# frozen_string_literal: true

module VagrantPlugins
  module DevCommands
    module Runner
      # Internal command runner
      class InternalCommand
        NAMESPACE_CMD   = VagrantPlugins::DevCommands::InternalCommand
        NAMESPACE_MODEL = VagrantPlugins::DevCommands::Model
        NAMESPACE_SPEC  = VagrantPlugins::DevCommands::InternalSpec

        COMMANDS = {
          'completion-data' => NAMESPACE_MODEL::Command.new(
            NAMESPACE_SPEC::COMPLETION_DATA
          ),
          'help' => NAMESPACE_MODEL::Command.new(
            NAMESPACE_SPEC::HELP
          ),
          'version' => NAMESPACE_MODEL::Command.new(
            NAMESPACE_SPEC::VERSION
          )
        }.freeze

        def initialize(plugin, argv, env, registry)
          @plugin   = plugin
          @argv     = argv
          @env      = env
          @registry = registry

          @internal = internal_commands
        end

        def run(command, args = nil)
          return nil unless @internal.key?(command)

          @internal[command].execute(args || @argv.drop(2))
        end

        private

        def internal_commands
          {
            'completion-data' => NAMESPACE_CMD::CompletionData.new(
              @env, @registry
            ),

            'help' => NAMESPACE_CMD::Help.new(@env, @registry),
            'version' => NAMESPACE_CMD::Version.new(@env)
          }
        end
      end
    end
  end
end
