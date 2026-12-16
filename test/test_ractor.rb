require 'helper'

class TestRactor < Minitest::Test
  def setup
    skip "no Ractor::Port" unless defined?(Ractor::Port)
  end

  def test_sessions_in_ractors
    ractors = 4.times.map do |i|
      Ractor.new(i) do |i|
        client = DS9::InMemory::Client.new
        server = Class.new(DS9::InMemory::Server) {
          def on_frame_recv frame
            return unless frame.headers? && frame.end_stream?
            @body = "ractor"
            submit_response frame.stream_id, [[":status", "200"]]
          end

          def on_data_source_read stream_id, length
            body, @body = @body, nil
            body
          end
        }.new
        client.submit_settings []
        server.submit_settings []
        client.request DS9::InMemory::REQUEST + [["x-ractor", i.to_s]]
        DS9::InMemory.pump client, server
        [server.requests[1][:headers].last, client.responses[1][:body], DS9::CLIENT_MAGIC.bytesize]
      end
    end

    ractors.each_with_index do |r, i|
      assert_equal [["x-ractor", i.to_s], "ractor", 24], r.value
    end
  end
end
