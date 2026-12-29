# The memory adapter's ETS table belongs to the process that first touches it.
# Creating it here keeps it alive for the whole run, so async tests can share it
# as long as each one saves under ids of its own.
Jido.Character.Persistence.Memory.clear_all()

ExUnit.start(exclude: [:load, :bench])
