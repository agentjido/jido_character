defmodule Jido.Character.MixProject do
  use Mix.Project

  @version "1.0.0"
  @source_url "https://github.com/agentjido/jido_character"

  def project do
    [
      app: :jido_character,
      version: @version,
      elixir: "~> 1.17",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      aliases: aliases(),

      # Package
      name: "Jido Character",
      description: description(),
      package: package(),

      # Documentation
      source_url: @source_url,
      homepage_url: "https://jido.run",
      docs: docs(),

      # Test coverage
      test_coverage: [tool: ExCoveralls, summary: [threshold: 90]],

      # Dialyzer
      dialyzer: [
        plt_local_path: "priv/plts/project.plt",
        plt_core_path: "priv/plts/core.plt"
      ]
    ]
  end

  defp description do
    "Extensible character definition and context rendering for AI agents in the Jido ecosystem."
  end

  defp package do
    [
      name: "jido_character",
      maintainers: ["Mike Hostetler"],
      licenses: ["Apache-2.0"],
      links: %{
        "Changelog" => "https://hexdocs.pm/jido_character/changelog.html",
        "Discord" => "https://jido.run/discord",
        "Documentation" => "https://hexdocs.pm/jido_character",
        "GitHub" => @source_url,
        "Website" => "https://jido.run"
      },
      files: ~w(lib .formatter.exs mix.exs README.md LICENSE CHANGELOG.md CONTRIBUTING.md AGENTS.md usage-rules.md)
    ]
  end

  defp docs do
    [
      main: "readme",
      source_ref: "v#{@version}",
      source_url: @source_url,
      extras: [
        {"README.md", title: "Overview"},
        "CHANGELOG.md",
        "CONTRIBUTING.md"
      ],
      groups_for_modules: [
        Core: [
          Jido.Character,
          Jido.Character.Definition
        ],
        Schemas: [
          Jido.Character.Schema,
          Jido.Character.Schema.Identity,
          Jido.Character.Schema.Personality,
          Jido.Character.Schema.Voice,
          Jido.Character.Schema.Memory,
          Jido.Character.Schema.MemoryEntry,
          Jido.Character.Schema.KnowledgeItem,
          Jido.Character.Schema.Trait
        ],
        Rendering: [
          Jido.Character.Renderer,
          Jido.Character.Context.Renderer,
          Jido.Character.Ontology.Renderer
        ],
        Persistence: [
          Jido.Character.Persistence.Adapter,
          Jido.Character.Persistence.Memory
        ]
      ]
    ]
  end

  def cli do
    [
      preferred_envs: [
        coveralls: :test,
        "coveralls.detail": :test,
        "coveralls.html": :test,
        "coveralls.github": :test
      ]
    ]
  end

  def application do
    [
      extra_applications: [:logger]
    ]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  # Plumbline requires Elixir 1.20. Keep it in the lock on older versions.
  defp plumbline_envs do
    if Version.match?(System.version(), "~> 1.20"), do: [:dev, :test], else: []
  end

  defp deps do
    [
      # Runtime dependencies
      {:zoi, "~> 0.18.11 or ~> 0.19.0 or ~> 0.20.1"},
      {:jason, "~> 1.4"},
      {:req_llm, "~> 1.29"},
      {:uniq, "~> 0.6"},

      # Dev/Test dependencies
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false},
      {:ex_doc, "~> 0.40.4", only: :dev, runtime: false},
      {:excoveralls, "~> 0.18", only: [:dev, :test]},
      {:git_hooks, "~> 0.8", only: [:dev, :test], runtime: false},
      {:git_ops, "~> 2.9", only: :dev, runtime: false},
      {:stream_data, "~> 1.0", only: [:dev, :test]},
      # Parses RDF exports in tests to prove their syntax.
      {:rdf, "~> 3.0", only: :test},
      {:plumbline, "1.0.0-rc.3", only: plumbline_envs(), runtime: false},
      {:ex_dna, "~> 1.6", only: [:dev, :test], runtime: false}
    ]
  end

  defp aliases do
    [
      setup: ["deps.get", &install_git_hooks/1],
      quality: [
        "format --check-formatted",
        "compile --warnings-as-errors",
        "credo --min-priority higher",
        "dialyzer"
      ],
      q: ["quality"]
    ]
  end

  defp install_git_hooks(args) do
    if Application.get_env(:git_hooks, :auto_install, false) do
      Mix.Task.run("git_hooks.install", args)
    end
  end
end
