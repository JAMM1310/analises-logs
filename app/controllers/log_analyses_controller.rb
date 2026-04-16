class LogAnalysesController < ApplicationController
  def index
    @analysis = default_analysis
    set_uploaded_log_state
  end

  def upload
    uploaded_file = upload_params[:log_file]
    return render_upload_error("Selecione um ficheiro de logs para carregar.") if uploaded_file.blank?

    purge_uploaded_log

    storage_dir = Rails.root.join("tmp", "uploaded_logs")
    FileUtils.mkdir_p(storage_dir)

    token = SecureRandom.uuid
    extension = File.extname(uploaded_file.original_filename.to_s).presence || ".log"
    stored_path = storage_dir.join("#{token}#{extension}")

    uploaded_file.tempfile.rewind if uploaded_file.respond_to?(:tempfile)
    IO.copy_stream(uploaded_file.tempfile || uploaded_file, stored_path)

    session[:uploaded_log] = {
      token: token,
      path: stored_path.to_s,
      original_filename: uploaded_file.original_filename.to_s,
      size: File.size(stored_path)
    }

    render json: {
      upload_token: token,
      filename: uploaded_file.original_filename.to_s,
      size: File.size(stored_path)
    }, status: :created
  end

  def search
    analyzer = LogAnalyzer.new(
      log_text: extract_log_text,
      log_type: analysis_params[:log_type],
      regex: analysis_params[:regex],
      page: analysis_params[:page]
    )

    @analysis = analyzer.call
    set_uploaded_log_state
    render :index, status: @analysis.success? ? :ok : :unprocessable_entity
  end

  def download
    analyzer = LogAnalyzer.new(
      log_text: extract_log_text,
      log_type: analysis_params[:log_type],
      regex: analysis_params[:regex],
      export_all: true
    )

    @analysis = analyzer.call
    set_uploaded_log_state
    return render :index, status: :unprocessable_entity unless @analysis.success?

    filename = download_filename(@analysis.log_type)
    send_data @analysis.result_text,
      filename: filename,
      type: "text/plain; charset=utf-8",
      disposition: "attachment"
  end

  private

  def analysis_params
    params.fetch(:analysis, {}).permit(:regex, :log_type, :upload_token, :page)
  end

  def upload_params
    params.fetch(:analysis, {}).permit(:log_file)
  end

  def extract_log_text
    uploaded_log = current_uploaded_log
    upload_token = analysis_params[:upload_token].to_s
    return "" if uploaded_log.blank? || upload_token.blank?
    return "" unless uploaded_log[:token].to_s == upload_token

    stored_path = uploaded_log[:path].to_s
    return "" unless stored_path.present? && File.exist?(stored_path)

    File.read(stored_path)
  rescue StandardError
    ""
  end

  def default_analysis
    LogAnalyzer::Result.new(
      success: true,
      errors: [],
      matches: [],
      total_lines: 0,
      matched_lines: 0,
      log_type: LogCatalog::DEFAULT_TYPE,
      regex: "",
      preview: "",
      result_text: "",
      page: 1,
      per_page: LogAnalyzer::DEFAULT_PER_PAGE,
      total_pages: 1
    )
  end

  def current_uploaded_log
    session[:uploaded_log]&.with_indifferent_access
  end

  def set_uploaded_log_state
    uploaded_log = current_uploaded_log
    @uploaded_log_token = uploaded_log&.dig(:token).to_s
    @uploaded_log_name = uploaded_log&.dig(:original_filename).to_s
    @uploaded_log_size = uploaded_log&.dig(:size).to_i
  end

  def purge_uploaded_log
    uploaded_log = current_uploaded_log
    return if uploaded_log.blank?

    stored_path = uploaded_log[:path].to_s
    File.delete(stored_path) if stored_path.present? && File.exist?(stored_path)
    session.delete(:uploaded_log)
  end

  def render_upload_error(message)
    render json: { error: message }, status: :unprocessable_entity
  end

  def download_filename(log_type)
    timestamp = Time.current.strftime("%Y%m%d-%H%M%S")
    "coincidencias-#{log_type}-#{timestamp}.txt"
  end
end
