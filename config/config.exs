import Config

if Mix.env() == :dev do
  config :git_ops,
    mix_project: Jido.Character.MixProject,
    changelog_file: "CHANGELOG.md",
    repository_url: "https://github.com/agentjido/jido_character",
    manage_mix_version?: true,
    manage_readme_version: false,
    version_tag_prefix: "v"

  # git_hooks writes to Git's effective hooks directory, which may be shared.
  # Only exit status 1 with no output means the key is unset.
  auto_install =
    System.find_executable("git") != nil and
      System.cmd("git", ["config", "--get", "core.hooksPath"], stderr_to_stdout: true) == {"", 1}

  config :git_hooks,
    auto_install: auto_install,
    verbose: true,
    hooks: [
      commit_msg: [
        tasks: [
          {:cmd, "MIX_ENV=dev mix git_ops.check_message", include_hook_args: true}
        ]
      ],
      pre_commit: [
        tasks: [
          {:mix_task, :format, ["--check-formatted"]}
        ]
      ],
      pre_push: [
        tasks: [
          {:mix_task, :test},
          {:mix_task, :quality}
        ]
      ]
    ]
end

if Mix.env() == :test do
  # The installer defaults to true and removes hooks absent from the test config.
  config :git_hooks, auto_install: false
end
