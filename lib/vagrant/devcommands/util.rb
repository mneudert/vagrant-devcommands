# frozen_string_literal: true

module VagrantPlugins
  module DevCommands
    # Utility module
    class Util
      # Returns argv with the machine as the first element, nil if none was passed.
      #
      # If a machine and a command share the name it is only used as the machine
      # if a command follows or if there is no other way to select the machine.
      def self.argv_with_machine(argv, env, registry)
        name, command = argv

        return [nil, *argv] unless machine_name?(name, env.machine_index)
        return argv if registry.available?(command)
        return [nil, *argv] if registry.available?(name) && machine_preselected?(name, env, registry)

        command ? argv : [name, name]
      end

      def self.collect_flags(flags)
        flags.collect do |key, _opts|
          "[--#{key}]"
        end
      end

      def self.collect_mandatory_params(params)
        params.collect do |key, opts|
          "--#{key}=<#{key}>" unless opts[:optional] || opts[:default]
        end
      end

      def self.collect_optional_params(params)
        params.collect do |key, opts|
          "[--#{key}=<#{key}>]" if opts[:optional] || opts[:default]
        end
      end

      def self.command_defs(name, registry)
        return registry.chains[name].commands if registry.valid_chain?(name)
        return [{ command: name }] unless registry.valid_command_alias?(name)

        command_alias = registry.command_aliases[name]

        [{ command: command_alias.command, machine: command_alias.machine }]
      end

      def self.did_you_mean(command, registry)
        alternatives = registry.commands.keys +
                       registry.chains.keys +
                       Registry::RESERVED_COMMANDS
        distances    = {}

        alternatives.each do |alternative|
          calculator             = Util::JaroWinkler.new(command, alternative)
          distances[alternative] = calculator.distance
        end

        distances
      end

      def self.machine_name?(name, machine_index)
        machine_index.any? { |machine| name == machine.name }
      end

      def self.machine_preselected?(name, env, registry)
        return true if env.machine_names.length == 1

        command_defs(name, registry).all? do |command_def|
          command_def[:machine] || registry.commands[command_def[:command]]&.machine
        end
      end

      def self.max_pad(items_list)
        paddings = items_list.map do |items|
          if items.nil? || items.empty?
            0
          else
            pad_to(items)
          end
        end

        paddings.max
      end

      def self.pad_to(items)
        items = items.keys unless items.is_a?(Array)

        items.map(&:length).max
      end

      def self.padded_columns(pad_to, left, right = nil)
        left  = left.to_s  unless left.is_a?(String)
        right = right.to_s unless right.is_a?(String)

        if right.nil?
          "     #{left}"
        else
          "     #{left.ljust(pad_to)}   #{right}"
        end
      end
    end
  end
end
