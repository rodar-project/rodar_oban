defmodule Rodar.Oban.TaskHandler do
  @moduledoc """
  A `Rodar.TaskHandler` implementation that enqueues work as Oban jobs.

  Instead of executing the task synchronously, this handler serializes the
  element and process context and schedules an `Oban.TaskWorker` job. The
  BPMN process waits for the job to complete (via a completion signal) rather
  than blocking the execution engine.

  Configure a specific task handler via the `oban:handler` BPMN attribute.
  The attribute value must be a module that implements `Rodar.TaskHandler`.
  """

  @behaviour Rodar.TaskHandler

  @impl true
  def token_in(element, context) do
    handler = get_handler(element)
    process_id = get_process_id(context)
    encoded_element = encode_term(element)

    {:ok, _job} =
      %{
        handler: to_string(handler),
        element: encoded_element,
        process_id: process_id
      }
      |> Rodar.Oban.TaskWorker.new()
      |> Oban.insert()

    {:ok, context}
  end

  defp get_handler(element) do
    # Elements are typically tuples: {type, attrs, children}
    case element do
      {_type, %{extensionElements: ext}, _} when is_map(ext) ->
        Map.get(ext, :"oban:handler", Rodar.TaskHandler.Default)

      _ ->
        Rodar.TaskHandler.Default
    end
  end

  defp get_process_id(context) when is_pid(context) do
    case Registry.keys(Rodar.ProcessRegistry, context) do
      [id | _] -> id
      [] -> :erlang.pid_to_list(context) |> List.to_string()
    end
  end

  defp encode_term(term) do
    term
    |> :erlang.term_to_binary()
    |> Base.encode64()
  end
end
