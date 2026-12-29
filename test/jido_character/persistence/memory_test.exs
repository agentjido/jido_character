defmodule Jido.Character.Persistence.MemoryTest do
  # The ETS table is shared, so every test saves under ids no other test uses.
  use ExUnit.Case, async: true

  alias Jido.Character.Persistence.Memory
  alias Jido.Character.Test.SimpleCharacter

  @defn SimpleCharacter.definition()

  test "save/2 stores a character that get/2 returns" do
    {:ok, char} = SimpleCharacter.new(%{id: "mem-get"})

    assert {:ok, %{id: "mem-get"}} = Memory.save(@defn, char)
    assert {:ok, %{id: "mem-get", name: "Simple"}} = Memory.get(@defn, "mem-get")
  end

  test "save/2 keeps partial years across a save and reload" do
    char = SimpleCharacter.new!(%{identity: %{age: 30, age_days: 0}})
    first = SimpleCharacter.evolve!(char, days: 200)
    assert {:ok, saved} = SimpleCharacter.save(first)
    assert {:ok, loaded} = Memory.get(@defn, saved.id)
    assert %{age: 31, age_days: 35} = SimpleCharacter.evolve!(loaded, days: 200).identity
  end

  test "save/2 saves a map with a string id under that id" do
    assert {:ok, %{"id" => "mem-str", id: "mem-str"}} = Memory.save(@defn, %{"id" => "mem-str", "name" => "S"})
    assert {:ok, %{"name" => "S"}} = Memory.get(@defn, "mem-str")
  end

  test "save/2 overwrites a character with the same id" do
    {:ok, char} = SimpleCharacter.new(%{id: "mem-overwrite", name: "First"})
    {:ok, _} = Memory.save(@defn, char)

    {:ok, updated} = SimpleCharacter.update(char, %{name: "Second"})
    {:ok, _} = Memory.save(@defn, updated)

    assert {:ok, %{name: "Second"}} = Memory.get(@defn, "mem-overwrite")
  end

  test "get/2 returns not_found for an unknown id" do
    assert {:error, :not_found} = Memory.get(@defn, "mem-never-saved")
  end

  test "delete/2 removes a character and succeeds when none exists" do
    {:ok, char} = SimpleCharacter.new(%{id: "mem-del"})
    {:ok, _} = Memory.save(@defn, char)

    assert :ok = Memory.delete(@defn, "mem-del")
    assert {:error, :not_found} = Memory.get(@defn, "mem-del")
    assert :ok = Memory.delete(@defn, "mem-never-existed")
  end

  test "the table is owned by a dedicated process, not the caller" do
    assert {:error, :not_found} = Memory.get(@defn, "mem-owner-check")
    owner = Process.whereis(Memory.TableOwner)
    assert is_pid(owner)
    assert owner != self()
    assert :ets.info(Memory, :owner) == owner
  end

  test "characters saved from a short-lived process survive its exit" do
    {:ok, char} = SimpleCharacter.new(%{id: "mem-short-lived"})

    task = Task.async(fn -> Memory.save(@defn, char) end)
    assert {:ok, %{id: "mem-short-lived"}} = Task.await(task)

    assert {:ok, %{id: "mem-short-lived"}} = Memory.get(@defn, "mem-short-lived")
  end

  test "save/1 on a character module uses its configured adapter" do
    {:ok, char} = SimpleCharacter.new(%{id: "mem-macro"})

    assert {:ok, %{id: "mem-macro"}} = SimpleCharacter.save(char)
    assert {:ok, %{id: "mem-macro"}} = Memory.get(@defn, "mem-macro")
  end
end
