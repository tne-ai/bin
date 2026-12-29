# ADR: AWS VPN and SSO login in install-aws.sh

Status: accepted, 2026-12-29

## Context

Reaching the TNE AWS environment needs the AWS Client VPN and an AWS SSO session. The `.ovpn` file sits in
1Password, the VPN login is SAML and opens the default browser, and `.envrc` also injected static AWS keys
that shadow SSO credentials.

## Decisions

- Install the AWS VPN Client from the Homebrew cask. A plain OpenVPN client cannot do the SAML login.
- Keep the `.ovpn` in 1Password as a Document. The item title is built from `VPN_HOSTER` and `VPN_ORG`, so the
  installer and `.envrc` share one definition. No credentials are stored in the file.
- Switch the default browser to Brave only for the VPN login, then restore it. It is not left as the permanent
  default. Only Safari, Chrome and similar defaults are switched, so a Brave default is left alone.
- Use SSO only. Comment out the static `AWS_ACCESS_KEY_ID` and `AWS_SECRET_ACCESS_KEY` lines in `.envrc` and
  `install-ai.sh`. `aws sso login` is needed every session, and the script says so.
- The script runs the credentials export, but it cannot export into the calling shell, so it prints the command.

## Consequences

- A tool that read the static keys from the environment now needs the SSO export first.
- Each default browser change shows a macOS confirmation dialog.
- The policy is the rule `r-cio101-aws-sso-login` (tne-plugins PR 6739).
