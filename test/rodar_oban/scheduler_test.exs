defmodule Rodar.Oban.SchedulerTest do
  use ExUnit.Case, async: false

  alias Rodar.Oban.Scheduler

  describe "encode_message/1 and decode_message/1" do
    test "round-trips a simple tuple" do
      msg = {:timer_fired, "node1", ["flow_out"]}
      assert Scheduler.decode_message(Scheduler.encode_message(msg)) == msg
    end

    test "round-trips a cycle tuple with atom" do
      msg = {:timer_cycle_fired, "node1", [], :infinite, 5000}
      assert Scheduler.decode_message(Scheduler.encode_message(msg)) == msg
    end

    test "round-trips complex nested structures" do
      msg = {:timer_fired, "node-#{:rand.uniform(1000)}", [%{id: "flow", meta: %{}}]}
      assert Scheduler.decode_message(Scheduler.encode_message(msg)) == msg
    end
  end
end
