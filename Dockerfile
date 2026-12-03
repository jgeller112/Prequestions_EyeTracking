FROM ubuntu:latest

RUN apt update -y && apt install -y curl

# Install the Nix package manager (Determinate Systems installer)
RUN curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install linux \
  --extra-conf "sandbox = false" \
  --init none \
  --no-confirm

ENV PATH="${PATH}:/nix/var/nix/profiles/default/bin"

# rstats-on-nix binary cache -> download precompiled packages instead of building from source
RUN mkdir -p /root/.config/nix && \
    echo "substituters = https://cache.nixos.org https://rstats-on-nix.cachix.org" > /root/.config/nix/nix.conf && \
    echo "trusted-public-keys = cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY= rstats-on-nix.cachix.org-1:vdiiVgocg6WeJrODIqdprZRUrhi1JzhBnXv7aWI6+F0=" >> /root/.config/nix/nix.conf

WORKDIR /project

# Copy only the pinned Nix environment first so editing the manuscript or analyses later
# doesn't invalidate this (slow) build layer. gen_env.R is the rix script that wrote
# default.nix (kept for reference; not run here).
COPY default.nix gen_env.R ./

# Build the exact, pinned environment from the committed default.nix
# (R 4.6.1, pinned R packages, brms/cogmod/stanli at fixed commits, Quarto).
RUN nix-build --cores 2 --max-jobs 1

# Install the stanli runtime library (libstanli) into the image so the container is ready
# to sample immediately. stanli is the Stan interpreter brms uses here instead of CmdStan:
# nothing is compiled, but its runtime is downloaded from GitHub rather than bundled.
# (The shell hook of default.nix runs the same call; it does nothing once installed.)
RUN nix-shell default.nix --run "Rscript -e 'stanli::stanli_install(quiet = TRUE); cat(stanli::stanli_runtime_path(), \"\n\")'"

# The rest of what's needed to actually render: the pipeline definition (_targets.R), the
# .Rprofile safety net (blocks install.packages() and keeps R pure inside nix-shell), the
# here anchor, the shared R code and scripts, the data and stimuli, the analysis documents
# with their results files (which the manuscript reads), and the manuscript itself.
# Fitted models are not copied (about 3 GB; see .dockerignore): download them inside the
# container with scripts/download_models.R, or the pipeline refits them.
COPY _targets.R .Rprofile .here ./
COPY R ./R
COPY scripts ./scripts
COPY data ./data
COPY stimuli ./stimuli
COPY scoring ./scoring
COPY power ./power
COPY codebooks ./codebooks
COPY analysis ./analysis
COPY manuscript ./manuscript

# Drop into an interactive, reproducible shell by default. Once inside:
#   Rscript -e 'targets::tar_make()'
# To render in one shot instead without an interactive session, override the
# command at `docker run` time -- see README for the exact invocation.
CMD ["nix-shell", "default.nix", "--pure"]
