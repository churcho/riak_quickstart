#!/bin/bash
set -e

echo "=== Phase 1: Installing System Dependencies ==="
# Install Homebrew deps
brew install autoconf automake libtool cmake openssl@3 asdf

# Add Erlang plugin to asdf
asdf plugin add erlang || true

echo "=== Phase 2: Building Erlang/OTP 28.3 ==="
echo "NOTE: This takes 10-20 minutes. Please wait."

# Configure build flags for macOS/OpenSSL
export KERL_CONFIGURE_OPTIONS="--with-ssl=$(brew --prefix openssl@3) --without-javac"

# Install Erlang 28.3 if not present
if ! asdf list erlang | grep -q "28.3"; then
    asdf install erlang 28.3
fi

# Set local version
asdf local erlang 28.3

echo "Setup complete. Verify with: erl -version"
