#!/usr/bin/env bash
## The above gets the latest bash on Mac or Ubuntu
##
## install the Amazon AWS components
## Use standard build environment layout
## Expects there to be aws keys in a key file
set -ue && SCRIPTNAME=$(basename "${BASH_SOURCE[0]}")
SCRIPT_DIR=${SCRIPT_DIR:=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}

# get command line options
OPTIND=1
DOWNLOAD="${DOWNLOAD:-false}"
APT_INSTALL=${APT_INSTALL:-false}
VPN_CONNECT="${VPN_CONNECT:-$([[ -t 0 ]] && echo true || echo false)}"
VERBOSE="${VERBOSE:-false}"
DEBUGGING="${DEBUGGING:-false}"
while getopts "hdvbfc" opt; do
	case "$opt" in
	h)
		echo "$SCRIPTNAME: install aws"
		echo "flags: -d : debug, -v : verbose, -h :help"
		echo "       -b use deprecated apt-get installer (default: $APT_INSTALL)"
		echo "  	 -f download directly from AWS (default: $DOWNLOAD)"
		echo "       -c connect the VPN: Brave as default browser for SAML login (default: $VPN_CONNECT, on in a terminal)"
		exit 0
		;;
	d)
		# invert the variable when flag is set
		DEBUGGING="$($DEBUGGING && echo false || echo true)"
		export DEBUGGING
		;;
	v)
		VERBOSE="$($VERBOSE && echo false || echo true)"
		export VERBOSE
		# add the -v which works for many commands
		if $VERBOSE; then export FLAGS+=" -v "; fi
		;;
	b)
		APT_INSTALL=true
		;;
	f)
		DOWNLOAD=true
		;;
	c)
		VPN_CONNECT=true
		;;
	*)
		echo "no -$opt" >&2
		;;
	esac
done
# shellcheck source=./include.sh
if [[ -e "$SCRIPT_DIR/include.sh" ]]; then source "$SCRIPT_DIR/include.sh"; fi
shift $((OPTIND - 1))
source_lib lib-install.sh lib-util.sh

#if command -v aws >/dev/null; then
#log_exit "installed already $(aws --version)"
#fi
PACKAGE+=(
	awscli
	aws-cdk
	s3cmd
)

# AWS Client VPN desktop app (Mac cask; the package_install below exits early on success)
if in_os mac; then
	log_verbose "installing AWS VPN Client cask"
	if ! cask_install aws-vpn-client; then
		log_warning "aws-vpn-client cask did not install"
	fi
	# import the 1Password .ovpn as a profile; names come from src/.envrc (VPN_*)
	VPN_OVPN_ITEM="${VPN_OVPN_ITEM:-${VPN_HOSTER:-Amazon AWS} ${VPN_ORG:-tne.ai} VPN Credential}"
	VPN_PROFILE="${VPN_PROFILE:-TNE Dev}"
	VPN_DIR="$HOME/.config/AWSVPNClient"
	VPN_OVPN="$VPN_DIR/OpenVpnConfigs/${VPN_PROFILE// /-}"
	VPN_JSON="$VPN_DIR/ConnectionProfiles"
	if ! command -v op >/dev/null || ! command -v jq >/dev/null; then
		log_warning "need op and jq to import VPN profile $VPN_PROFILE"
	elif [[ -e $VPN_JSON ]] && jq -e --arg n "$VPN_PROFILE" '.ConnectionProfiles[]?|select(.ProfileName==$n)' "$VPN_JSON" >/dev/null; then
		log_verbose "VPN profile $VPN_PROFILE already imported"
	else
		log_verbose "importing VPN profile $VPN_PROFILE from 1Password item $VPN_OVPN_ITEM"
		mkdir -p "$VPN_DIR/OpenVpnConfigs"
		if op document get "$VPN_OVPN_ITEM" --out-file "$VPN_OVPN" --force; then
			# endpoint id and region come from the remote line cvpn-endpoint-ID.prod.clientvpn.REGION.amazonaws.com
			host=$(awk '$1=="remote"{print $2; exit}' "$VPN_OVPN")
			endpoint=${host%%.*}
			region=$(cut -d. -f4 <<<"$host")
			# auth-federate means SAML (FederatedAuthType 1)
			federated=0
			if grep -q '^auth-federate' "$VPN_OVPN"; then federated=1; fi
			[[ -e $VPN_JSON ]] || echo '{"Version":"1","LastSelectedProfileIndex":0,"ConnectionProfiles":[]}' >"$VPN_JSON"
			tmp=$(mktemp)
			jq --arg n "$VPN_PROFILE" --arg p "$VPN_OVPN" --arg e "$endpoint" --arg r "$region" --argjson f "$federated" \
				'.ConnectionProfiles += [{ProfileName:$n,OvpnConfigFilePath:$p,CvpnEndpointId:$e,CvpnEndpointRegion:$r,CompatibilityVersion:"2",FederatedAuthType:$f}]' \
				"$VPN_JSON" >"$tmp" && mv "$tmp" "$VPN_JSON"
			log_verbose "imported VPN profile $VPN_PROFILE"
		else
			log_warning "could not read 1Password item $VPN_OVPN_ITEM"
		fi
	fi
	# only the VPN SAML login needs Brave: switch if needed, restore as soon as the VPN is up
	if $VPN_CONNECT && [[ -d "/Applications/AWS VPN Client" ]]; then
		if ! command -v defaultbrowser >/dev/null; then brew install defaultbrowser; fi
		# the default is marked with a * in the list; with none marked macOS is using Safari
		previous=$(defaultbrowser | sed -n 's/^\* //p')
		previous=${previous:-safari}
		if [[ $previous != browser ]]; then # defaultbrowser calls Brave "browser"
			log_verbose "default browser is $previous, switching to Brave (macOS asks to confirm)"
			trap 'defaultbrowser "$previous"' EXIT
			defaultbrowser browser
		fi
		open -a "AWS VPN Client"
		read -r -p "Connect to $VPN_PROFILE and sign in with Brave, then press Enter to restore $previous: " _
		if [[ $previous != browser ]]; then
			defaultbrowser "$previous"
			trap - EXIT
		fi

		# SSO login uses whatever the default browser is again
		log_message "aws sso login must be run every session: the token expires, so repeat it whenever AWS calls start failing"
		sso_session=$(awk '/^\[sso-session /{gsub(/\]/,"",$2); print $2; exit}' "$HOME/.aws/config" 2>/dev/null || true)
		if [[ -n ${AWS_PROFILE:-} ]]; then
			aws sso login --profile "$AWS_PROFILE" || log_warning "aws sso login failed"
		elif [[ -n $sso_session ]]; then
			aws sso login --sso-session "$sso_session" || log_warning "aws sso login failed"
		else
			log_warning "no sso-session in ~/.aws/config; run aws configure sso first"
		fi
		# a script cannot export into the calling shell, so this only covers the rest of this run
		eval "$(aws configure export-credentials --format env)" || log_warning "could not export SSO credentials"
		# shellcheck disable=SC2016 # the command is shown literally, not expanded
		log_message 'to use the SSO credentials in your own shell run: eval "$(aws configure export-credentials --format env)"'
	fi
fi

log_verbose "Installing ${PACKAGE[*]}"
if package_install "${PACKAGE[@]}"; then
	log_exit "Installed ${PACKAGE[*]}"
fi

if in_os mac; then
	log_verbose "installing awscli if brew install failed"
	if ! command -v aws && [[ $(command -v python) =~ /opt/local ]]; then
		log_warning running with Macport python and this does not seem to work but try anyway
		# https://trac.macports.org/ticket/50063
		# https://trac.macports.org/ticket/49575 has a manual dependency on docutils
		if command -v port; then
			sudo port install py27-awscli awscli_select py27-docutils
			sudo port select awscli py27-awscli
		fi
	fi
	log_exit "Mac installed"
fi

NODE_PACKAGE=(
	aws-cdk
)
log_verbose "Install ${NODE_PACKAGE[*]}"
npm_install -g "${NODE_PACKAGE[@]}"

log_verbose "Linux installation started"
if $APT_INSTALL; then
	# https://stackoverflow.com/questions/36969391/how-to-upgrade-aws-cli-to-the-latest-version
	log_verbose package install
	package_install awscli
	# pipx_install --user --upgrade awscli
	log_exit "install awscli"

	if ! in_os docker; then
		# Debian does not have ntpdate by default
		if ! command -v ntpdate; then
			log_verbose ntp install
			package_install ntpdate
		fi
		# VMware can get out of date so force a time update
		log_verbose Need to time synchronize because aws will not allow out of date clients
		# -u so it works on Mac too
		# http://osxdaily.com/2012/07/04/set-system-time-mac-os-x-command-line/
		sudo ntpdate -u pool.ntp.org
	fi

fi

if $DOWNLOAD; then
	# the only way in August 2020 to get AWS CLI v2 official way:w
	log_verbose bundled install as the last try
	download_url "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" \
		"awscliv2.zip"
	pushd >/dev/null "$WS_DIR/cache"
	log_verbose unpackaging awscli source
	package_install unzip
	unzip -oq awscliv2.zip
	log_verbose building aws cli from source
	if ! sudo ./aws/install; then
		log_warning "Installation failed do ypu and to upgrade instead"
	fi
	pushd >/dev/null
	log_exit bundle installed
# as of August 2020 no more pip install
# package_install python-pip
# http://docs.aws.amazon.com/cli/latest/userguide/installing.html
# --upgrade means update all requirements
# --user means install for current user only not for all users
# pip_install --upgrade --user awscli
# pipx_install awscli
# log_exit "pip install succeeded"

fi
