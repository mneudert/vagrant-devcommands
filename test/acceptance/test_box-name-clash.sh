result=$(trim "$(bundle exec vagrant run primary)")

[[ ${result} == 'primary.vagrant.devcommands' ]] || {
	echo 'Configured machine for "command == machine" not used...'
	echo "Got result: '${result}'"
	exit 1
}

result=$(trim "$(bundle exec vagrant run primary primary)")

[[ ${result} == 'primary.vagrant.devcommands' ]] || {
	echo 'Name passed using argv not used for "command == machine"...'
	echo "Got result: '${result}'"
	exit 1
}

result=$(trim "$(bundle exec vagrant run secondary primary)")

[[ ${result} == 'secondary.vagrant.devcommands' ]] || {
	echo 'Machine passed using argv not used for "command == machine"...'
	echo "Got result: '${result}'"
	exit 1
}

result=$(trim "$(bundle exec vagrant run secondary)")

[[ ${result} == '[primary.vagrant.devcommands ]' ]] || {
	echo 'Configured machine for command with name of another machine not used...'
	echo "Got result: '${result}'"
	exit 1
}

result=$(trim "$(bundle exec vagrant run secondary --some=value)")

[[ ${result} == '[primary.vagrant.devcommands --some=value]' ]] || {
	echo 'Argv not passed to command for "command == machine"...'
	echo "Got result: '${result}'"
	exit 1
}

result=$(trim "$(bundle exec vagrant run secondary secondary --some=value)")

[[ ${result} == '[secondary.vagrant.devcommands --some=value]' ]] || {
	echo 'Machine passed using argv not used for "command == machine" with argv...'
	echo "Got result: '${result}'"
	exit 1
}
