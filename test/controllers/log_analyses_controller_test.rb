require "test_helper"

class LogAnalysesControllerTest < ActionDispatch::IntegrationTest
  def upload_log(content, filename: "sample.log")
    file = Tempfile.new([ File.basename(filename, ".log"), ".log" ])
    file.write(content)
    file.rewind

    post upload_log_analyses_path, params: {
      analysis: {
        log_file: Rack::Test::UploadedFile.new(file.path, "text/plain")
      }
    }

    assert_response :created
    JSON.parse(response.body).fetch("upload_token")
  ensure
    file.close!
  end

  test "shows analyzer page" do
    get root_path

    assert_response :success
    assert_includes response.body, "Analisador de Logs"
  end

  test "redirects get search requests back to analyzer root" do
    get search_log_analyses_path

    assert_redirected_to root_path
  end

  test "returns analysis results for valid params" do
    upload_token = upload_log("10.0.0.1 GET /api/v1/users\n10.0.0.1 DELETE /api/v1/users/1")

    post search_log_analyses_path, params: {
      analysis: {
        log_type: "nginx",
        regex: "(GET|POST)",
        upload_token: upload_token
      }
    }

    assert_response :success
    assert_includes response.body, "Correspondências"
  end

  test "shows matched lines in result textarea when uploaded file has content" do
    upload_token = upload_log(
      "132.251.193.4 - - [07/Jan/2026:12:11:45 -0500] \"GET /admin/ HTTP/1.1\" 304 -",
      filename: "access.log"
    )

    post search_log_analyses_path, params: {
      analysis: {
        log_type: "apache",
        regex: "(GET|POST)\\s+/admin(?:/[^\"\\s?]*)?\\S*\\s+HTTP/1\\.1",
        upload_token: upload_token
      }
    }

    assert_response :success
    assert_includes response.body, "/admin/"
  end

  test "downloads all matches as text attachment" do
    upload_token = upload_log(
      "132.251.193.4 - - [07/Jan/2026:12:11:45 -0500] \"GET /admin/ HTTP/1.1\" 304 -\n" \
      "132.251.193.4 - - [07/Jan/2026:12:11:46 -0500] \"POST /admin/login HTTP/1.1\" 200 512",
      filename: "access.log"
    )

    post download_log_analyses_path, params: {
      analysis: {
        log_type: "apache",
        regex: "(GET|POST)\\s+/admin(?:/[^\"\\s?]*)?\\S*\\s+HTTP/1\\.1",
        upload_token: upload_token
      }
    }

    assert_response :success
    assert_includes response.headers["Content-Disposition"], "attachment"
    assert_includes response.body, "/admin/"
    assert_includes response.body, "/admin/login"
  end

  test "returns unprocessable entity for invalid params" do
    post search_log_analyses_path, params: {
      analysis: {
        log_type: "apache",
        regex: ""
      }
    }

    assert_response :unprocessable_entity
    assert_includes response.body, "Erro de validação"
    assert_includes response.body, "Tem de carregar um ficheiro de logs."
  end
end
