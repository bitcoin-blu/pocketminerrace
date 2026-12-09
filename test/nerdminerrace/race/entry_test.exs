defmodule Nerdminerrace.Race.EntryTest do
  use Nerdminerrace.DataCase, async: true

  alias Nerdminerrace.Race
  alias Nerdminerrace.Race.{Field, Meeting}
  alias Nerdminerrace.Repo

  test "an open race appends the new distance and keeps the samples already stored" do
    address = hd(Field.addresses())
    meeting = Race.start_meeting(1)

    Race.replace_entries(meeting, [
      %{address: address, distance: 12.5, samples: [1.0, 2.0, 12.5]}
    ])

    [entry] = Race.entries(meeting.id)
    assert entry.distance == 12.5
    assert entry.samples == [12.5]

    Race.replace_entries(meeting, [
      %{address: address, distance: 20.0, samples: [12.5, 20.0]}
    ])

    [entry] = Race.entries(meeting.id)
    assert entry.distance == 20.0
    assert entry.samples == [12.5, 20.0]
  end

  test "finishing or aborting a race deletes its distances" do
    address = hd(Field.addresses())
    finished = Race.start_meeting(1)
    aborted = Race.start_meeting(2, class_index: 1)

    Race.replace_entries(finished, [%{address: address, distance: 4.0, samples: [4.0]}])
    Race.replace_entries(aborted, [%{address: address, distance: 8.0, samples: [8.0]}])

    Race.close_meeting(finished, 10)
    Race.abort_meeting(aborted)

    assert Race.entries(finished.id) == []
    assert Race.entries(aborted.id) == []
  end

  test "delete_closed_entries keeps the open race" do
    address = hd(Field.addresses())
    open = Race.start_meeting(1)
    closed = Race.start_meeting(2, class_index: 1)

    Race.replace_entries(open, [%{address: address, distance: 4.0, samples: [4.0]}])
    Race.replace_entries(closed, [%{address: address, distance: 9.0, samples: [9.0]}])

    closed
    |> Meeting.changeset(%{status: "finished", end_height: 3})
    |> Repo.update!()

    Race.delete_closed_entries()

    assert length(Race.entries(open.id)) == 1
    assert Race.entries(closed.id) == []
  end
end
