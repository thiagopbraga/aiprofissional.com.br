module Content
  module Admin
    # Upload Markdown files exported from Notion, Google Docs or the old site.
    class ImportsController < BaseController
      MAX_FILES = 100
      MAX_FILE_SIZE = 1.megabyte

      def new
      end

      def create
        files = Array(params[:files]).compact_blank.select { |file| file.respond_to?(:original_filename) }
        return redirect_to(new_admin_import_path, alert: "Escolha ao menos um arquivo .md.") if files.empty?
        return redirect_to(new_admin_import_path, alert: "Envie no máximo #{MAX_FILES} arquivos por vez.") if files.size > MAX_FILES

        oversized, files = files.partition { |file| file.size > MAX_FILE_SIZE }
        importer = Importer.new(
          category: params[:category].presence || "artigos",
          status: params[:status] == "published" ? "published" : "draft",
          update: params[:update] == "1",
          dry_run: params[:dry_run] == "1"
        )

        @dry_run = params[:dry_run] == "1"
        @results = importer.import(files) + oversized.map do |file|
          Importer::Result.new(file: file.original_filename, action: :invalid, slug: nil, title: nil, message: "maior que 1 MB", warnings: [])
        end
        render :new
      end
    end
  end
end
