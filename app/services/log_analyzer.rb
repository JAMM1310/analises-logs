class LogAnalyzer
  DEFAULT_PER_PAGE = 50

  Result = Struct.new(
    :success,
    :errors,
    :matches,
    :total_lines,
    :matched_lines,
    :log_type,
    :regex,
    :preview,
    :result_text,
    :page,
    :per_page,
    :total_pages,
    keyword_init: true
  ) do
    def success?
      success
    end
  end

  def initialize(log_text:, log_type:, regex:, page: 1, per_page: DEFAULT_PER_PAGE, export_all: false)
    @log_text = log_text.to_s
    @log_type = log_type.to_s.downcase
    @regex = regex.to_s
    @page = [ page.to_i, 1 ].max
    @per_page = [ per_page.to_i, 1 ].max
    @export_all = export_all
  end

  def call
    validation_errors = validate_inputs
    return build_error_result(validation_errors) if validation_errors.any?

    matcher = Regexp.new(@regex)
    analysis = analyze_lines(matcher)

    Result.new(
      success: true,
      errors: [],
      matches: analysis[:matches],
      total_lines: analysis[:total_lines],
      matched_lines: analysis[:total_matches],
      log_type: @log_type,
      regex: @regex,
      preview: @log_text.first(1_000),
      result_text: build_result_text(analysis[:matches], analysis[:total_matches]),
      page: @page,
      per_page: @per_page,
      total_pages: total_pages_for(analysis[:total_matches])
    )
  rescue RegexpError => error
    build_error_result([ "Expressão regular inválida: #{error.message}" ])
  end

  private

  def validate_inputs
    errors = []
    errors << "Selecione um tipo de log válido." unless LogCatalog.valid_type?(@log_type)
    errors << "Tem de carregar um ficheiro de logs." if @log_text.strip.empty?
    errors << "Tem de introduzir uma expressão regular para a pesquisa." if @regex.strip.empty?
    errors
  end

  def analyze_lines(matcher)
    matches = []
    total_lines = 0
    total_matches = 0
    start_index = ((@page - 1) * @per_page) + 1
    end_index = start_index + @per_page - 1

    @log_text.each_line(chomp: true).with_index(1) do |line, line_number|
      total_lines = line_number
      next unless line.match?(matcher)

      total_matches += 1
      next if !@export_all && (total_matches < start_index || total_matches > end_index)

      match_data = line.match(matcher)

      matches << {
        line_number: line_number,
        line: line,
        captures: match_data&.captures || []
      }
    end

    {
      matches: matches,
      total_lines: total_lines,
      total_matches: total_matches
    }
  end

  def build_error_result(errors)
    Result.new(
      success: false,
      errors: errors,
      matches: [],
      total_lines: @log_text.lines.count,
      matched_lines: 0,
      log_type: @log_type,
      regex: @regex,
      preview: @log_text.first(1_000),
      result_text: "",
      page: @page,
      per_page: @per_page,
      total_pages: 1
    )
  end

  def build_result_text(matches, total_matches)
    return "Não foram encontradas correspondências para esta expressão regular." if matches.empty?

    header =
      if @export_all
        "A mostrar todas as #{total_matches} correspondências encontradas.\n\n"
      else
        first_match_index = ((@page - 1) * @per_page) + 1
        last_match_index = first_match_index + matches.size - 1
        "A mostrar correspondências #{first_match_index}-#{last_match_index} de #{total_matches}.\n\n"
      end

    header + matches.map do |match|
      "[Linha #{match[:line_number]}] #{match[:line]}"
    end.join("\n")
  end

  def total_pages_for(total_matches)
    [ (total_matches.to_f / @per_page).ceil, 1 ].max
  end
end
