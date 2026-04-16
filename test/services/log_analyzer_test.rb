require "test_helper"

class LogAnalyzerTest < ActiveSupport::TestCase
  test "returns matches when regex is valid" do
    log_text = <<~LOG
      127.0.0.1 - - [16/Apr/2026:10:00:00 +0000] "GET /health HTTP/1.1" 200 12
      127.0.0.1 - - [16/Apr/2026:10:00:01 +0000] "POST /login HTTP/1.1" 401 88
    LOG

    result = LogAnalyzer.new(
      log_text: log_text,
      log_type: "apache",
      regex: "(GET|POST)\\s(\\/\\w+)"
    ).call

    assert_predicate result, :success?
    assert_equal 2, result.matched_lines
    assert_equal [ "GET", "/health" ], result.matches.first[:captures]
  end

  test "accepts additional enterprise server log types" do
    result = LogAnalyzer.new(
      log_text: "Failed password for invalid user admin from 10.0.0.8 port 22 ssh2",
      log_type: "openssh",
      regex: "Failed password"
    ).call

    assert_predicate result, :success?
    assert_equal "openssh", result.log_type
    assert_equal 1, result.matched_lines
  end

  test "matches apache signalr paths with leading slash regex" do
    log_text = <<~LOG
      132.251.193.4 - - [07/Jan/2026:12:11:47 -0500] "POST /signalr/negotiate?enc_auth_token=abc HTTP/1.1" 200 316
      132.251.193.4 - - [07/Jan/2026:12:11:48 -0500] "GET /signalr-chat?enc_auth_token=def HTTP/1.1" 200 128
    LOG

    result = LogAnalyzer.new(
      log_text: log_text,
      log_type: "apache",
      regex: "/signalr(?:-chat)?(?:/[^\"\\s?]*)?\\S*"
    ).call

    assert_predicate result, :success?
    assert_equal 2, result.matched_lines
    assert_includes result.result_text, "/signalr/negotiate"
    assert_includes result.result_text, "/signalr-chat"
  end

  test "paginates regex results while keeping total matches" do
    log_text = <<~LOG
      10.0.0.1 - - [16/Apr/2026:10:00:00 +0000] "GET /signalr HTTP/1.1" 200 12
      10.0.0.2 - - [16/Apr/2026:10:00:01 +0000] "GET /signalr HTTP/1.1" 200 12
      10.0.0.3 - - [16/Apr/2026:10:00:02 +0000] "GET /signalr HTTP/1.1" 200 12
      10.0.0.4 - - [16/Apr/2026:10:00:03 +0000] "GET /signalr HTTP/1.1" 200 12
    LOG

    result = LogAnalyzer.new(
      log_text: log_text,
      log_type: "apache",
      regex: "/signalr",
      page: 2,
      per_page: 2
    ).call

    assert_predicate result, :success?
    assert_equal 4, result.matched_lines
    assert_equal 2, result.matches.size
    assert_equal 2, result.page
    assert_equal 2, result.total_pages
    assert_equal 3, result.matches.first[:line_number]
    assert_includes result.result_text, "A mostrar correspondências 3-4 de 4."
  end

  test "returns validation errors for invalid input" do
    result = LogAnalyzer.new(
      log_text: "",
      log_type: "unknown",
      regex: ""
    ).call

    assert_not result.success?
    assert_includes result.errors, "Selecione um tipo de log válido."
    assert_includes result.errors, "Tem de carregar um ficheiro de logs."
    assert_includes result.errors, "Tem de introduzir uma expressão regular para a pesquisa."
  end

  test "returns error for malformed regex" do
    result = LogAnalyzer.new(
      log_text: "Failed password for root",
      log_type: "openssh",
      regex: "("
    ).call

    assert_not result.success?
    assert_match(/Expressão regular inválida/i, result.errors.first)
  end
end
