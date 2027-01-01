# frozen_string_literal: true

require "date"
require "relaton/bipm"

module Metanorma
  module Jcgm
    module Document
      class Builder
        # The JCGM bibliographic record: titles per language, the document
        # identifier from the flavor template, the committee contributor,
        # edition, version, status, copyright, dates and the JCGM extension,
        # parsed into the JCGM bibliographic item model.
        class Bibdata
          B = ::Relaton::Bib

          DATETYPES = %w[
            published accessed created implemented obsoleted confirmed updated
            corrected issued circulated unchanged received vote-started
            vote-ended announced
          ].freeze

          TITLE_TYPES = %w[cover appendix annex part subpart provenance].freeze

          # The numeric part, subpart, appendix and annex titles the BIPM
          # front end prefixes with a label from its i18n table ("Part 1",
          # "Appendix II"), keyed by their i18n label key.
          TITLE_PREFIX_LABELS = {
            part: "level4_ancillary",
            subpart: "level5_ancillary",
            appendix: "level3_ancillary",
            annex: "level2_ancillary",
          }.freeze

          # The extension renders without a schema-version attribute.
          class JcgmExt < ::Relaton::Bipm::Ext
            def get_schema_version = nil
          end

          # The personal contributor role with a free-text description
          # renders the text directly in the role element.
          class PersonalRole < B::Contributor::Role
            attribute :content, :string

            xml do
              root "role"
              map_attribute "type", to: :type
              map_content to: :content
            end
          end

          def self.build(node, converter: nil)
            new(node, converter).build
          end

          def initialize(node, converter = nil)
            @node = node
            @converter = converter
          end

          def build
            ext = extension
            item = ::Relaton::Bipm::ItemData.new(
              type: "standard",
              title: titles,
              docidentifier: identifiers,
              docnumber: attr("docnumber"),
              date: dates,
              contributor: contributors,
              edition: edition,
              version: version,
              language: [language],
              script: [script],
              status: status,
              copyright: copyright,
              ext: ext,
              relation: relations,
            )
            item.schema_version = nil
            jcgm_item(item)
          end

          # The JCGM document root models bibdata as the JCGM bibliographic
          # item; the record is built through the Relaton BIPM item and
          # parsed into the JCGM model so the document carries the typed
          # model its renderers read.
          def jcgm_item(item)
            jb = ::Metanorma::Jcgm::Document::Metadata::JcgmBibliographicItem
              .from_xml(item.to_xml(bibdata: true))
            jb.schema_version = nil
            jb
          end

          private

          def attr(name)
            @node.attr(name)
          end

          def configuration
            Metanorma::Jcgm.configuration
          end

          def language
            value = attr("language")
            value.nil? || value.empty? ? "en" : value
          end

          def script
            value = attr("script")
            value.nil? || value.empty? ? Metanorma::Utils.default_script(language) : value
          end

          def org_short
            configuration.organization_name_short.to_s
          end

          def default_publisher_name
            long = configuration.organization_name_long
            name = if long.is_a?(Hash)
                     long[language] || long[language.to_sym] ||
                       long["en"] || long[:en]
                   else
                     long
                   end
            value = name.to_s
            value.empty? ? org_short : value
          end

          # ---- titles ----

          def titles
            list = []
            titles_languages.each do |lang|
              add_title(list, attr("title-#{lang}"), lang, "title-main")
              TITLE_TYPES.each do |type|
                value = attr("title-#{type}-#{lang}")
                add_title(list, value, lang, "title-#{type}")
              end
              add_title_prefixes(list, lang)
            end
            list
          end

          # The JCGM front end titles the document in English and French.
          def titles_languages
            %w(en fr)
          end

          # The numeric part, subpart, appendix and annex prefix titles the
          # legacy front end adds after the typed titles, in the i18n label
          # of the document language ("Part\u00a01", "Appendix\u00a0II").
          def add_title_prefixes(list, lang)
            title_numbers.each do |type, value|
              next if value.nil? || value.empty?

              prefix = title_prefix_label(lang, type) or next
              add_title(list, "#{prefix}\u00a0#{value}", lang,
                        "title-#{type}-prefix")
            end
          end

          def title_numbers
            part, subpart = attr("partnumber").to_s.split("-")
            { part: part, subpart: subpart, appendix: attr("appendix-id"),
              annex: attr("annex-id") }
          end

          def title_prefix_label(lang, type)
            key = TITLE_PREFIX_LABELS.fetch(type)
            if %i[appendix annex].include?(type) && document_scheme == "2019"
              key = "#{key}_2019"
            end
            @i18n ||= {}
            @i18n[lang.to_sym] ||= ::Metanorma::Jcgm::I18n.new(
              lang, Metanorma::Utils.default_script(lang),
            )
            @i18n[lang.to_sym].get.dig(key)
          end

          def document_scheme
            attr("document-scheme").to_s
          end

          def add_title(list, text, language, type)
            return if text.nil? || text.empty?

            list << B::Title.new(
              type: type,
              content: Metanorma::Document::Builder::Source::AsciiDoc::Replacements.apply(text.to_s),
              language: language,
            )
          end

          # ---- identifiers ----

          def identifiers
            list = [primary_identifier]
            if identifier_parts.any?
              list << B::Docidentifier.new(
                type: "JCGM-parent-document",
                content: primary_identifier_content,
              )
            end
            list << docidentifier(attr("isbn"), "ISBN")
            list << docidentifier(attr("isbn10"), "ISBN10")
            csv_split(attr("docidentifier-additional")).each do |entry|
              type, value = entry.split(":", 2)
              list << docidentifier(value, type)
            end
            list.compact
          end

          def primary_identifier
            B::Docidentifier.new(
              type: attr("publisher_abbr") || attr("publisher") || org_short,
              content: enhanced_primary_identifier,
              primary: true,
            )
          end

          # The legacy identifier cleanup: the structured identifier
          # parts append to the primary docidentifier, while the unmodified
          # identifier stays as the JCGM-parent-document identifier.
          def identifier_parts
            part, subpart = attr("partnumber").to_s.split("-")
            { part: part, subpart: subpart, appendix: attr("appendix-id"),
              annex: attr("annex-id") }
              .reject { |_, value| value.nil? || value.empty? }
          end

          def enhanced_primary_identifier
            parts = identifier_parts
            ret = primary_identifier_content.to_s.dup
            ret << "-#{parts[:part]}" if parts[:part]
            ret << "-#{parts[:subpart]}" if parts[:subpart]
            ret << " A#{parts[:appendix]}" if parts[:appendix]
            ret << ".#{parts[:annex]}" if parts[:annex]
            ret
          end

          def primary_identifier_content
            explicit = attr("docidentifier")
            return explicit unless explicit.nil? || explicit.empty?

            template = configuration.docid_template ||
              "{{ agency }} {{ docnumeric }}"
            expand_docid_template(template)
          end

          def expand_docid_template(template)
            docnumber = attr("docnumber").to_s
            template.gsub(/\{\{\s*([A-Za-z0-9_]+)\s*\}\}/) do
              case Regexp.last_match(1)
              when "org_abbrev", "agency", "organization_name_short" then org_short
              when "docnumeric", "docnumber" then docnumber
              else ""
              end
            end.strip
          end

          def docidentifier(value, type)
            return nil if value.nil? || value.empty?

            B::Docidentifier.new(type: type, content: value)
          end

          # ---- dates ----

          def dates
            list = DATETYPES.filter_map do |type|
              value = attr("#{type}-date")
              date_model(type, value) if value && !value.empty?
            end
            @node.attributes.each_key do |name|
              next unless name == "date" || /\Adate_\d+\z/.match?(name)

              type, value = attr(name).to_s.split(/ /, 2)
              list << date_model(type, value) if type
            end
            if @node.attr?("revdate")
              # Preserve the authored revised date verbatim: the Relaton date
              # cast would read `11-1974` as the year 1974 alone.
              at = ::Relaton::Bib::StringDate::Value.new(
                attr("revdate").to_s,
              )
              list << B::Date.new(type: "updated", at: at)
            end
            list
          end

          # Authored dates may be free-form (e.g. a placeholder such as "D");
          # the Relaton cast drops values it cannot parse, so preserve those
          # verbatim as the revised date branch does.
          def date_model(type, value)
            date = B::Date.new(type: type, at: value)
            return date unless date.at.nil?

            B::Date.new(
              type: type,
              at: ::Relaton::Bib::StringDate::Value.new(value.to_s),
            )
          end

          # ---- contributors ----

          def contributors
            list = []
            list.concat(author_contributors)
            list.concat(committee_contributors)
            list << contributor("publisher",
                                organization: organization(default_publisher_name,
                                                           org_short))
            list.concat(sponsor_contributors)
            list
          end

          def author_contributors
            list = []
            if (corp = attr("corporate-author")) && !corp.empty?
              csv_split(corp).each do |name|
                list << contributor("author", organization: organization(name))
              end
            else
              list << contributor("author",
                                  organization: organization(default_publisher_name,
                                                             org_short))
            end
            list.concat(personal_contributors)
            list
          end

          def personal_contributors
            list = []
            suffix = ""
            i = 1
            loop do
              fullname = attr("fullname#{suffix}")
              surname = attr("surname#{suffix}")
              break if fullname.to_s.empty? && surname.to_s.empty?

              list << personal_contributor(suffix)
              i += 1
              suffix = "_#{i}"
            end
            list
          end

          def personal_contributor(suffix)
            B::Contributor.new(
              role: [personal_role(suffix)],
              person: B::Person.new(
                name: personal_name(suffix),
                affiliation: personal_affiliations(suffix),
                phone: personal_phones(suffix),
                email: personal_emails(suffix),
              ),
            )
          end

          def personal_name(suffix)
            fullname = attr("fullname#{suffix}")
            if fullname.nil? || fullname.empty?
              B::FullName.new(
                forename: [B::FullNameType::Forename.new(
                  content: attr("givenname#{suffix}").to_s,
                )],
                surname: B::LocalizedString.new(
                  content: attr("surname#{suffix}").to_s,
                ),
              )
            else
              B::FullName.new(
                completename: B::LocalizedString.new(content: fullname),
              )
            end
          end

          def personal_role(suffix)
            value = attr("role#{suffix}").to_s
            role = value.downcase
            return B::Contributor::Role.new(type: "author") if
              role.empty? || role == "author"
            return B::Contributor::Role.new(type: "editor") if role == "editor"

            PersonalRole.new(type: "editor", content: value)
          end

          # An authored empty affiliation attribute still yields the empty
          # affiliation element (organization with no name), as legacy did;
          # only an attribute that is absent leaves the person unaffiliated.
          def personal_affiliations(suffix)
            name = attr("affiliation#{suffix}")
            return [] if name.nil?

            organization = if name.empty?
                             B::Organization.new
                           else
                             B::Organization.new(
                               name: [B::TypedLocalizedString.new(content: name)],
                             )
                           end
            [B::Affiliation.new(organization: organization)]
          end

          def personal_phones(suffix)
            list = []
            phone = attr("phone#{suffix}")
            unless phone.nil? || phone.empty?
              list << B::Phone.new(content: phone)
            end
            fax = attr("fax#{suffix}")
            unless fax.nil? || fax.empty?
              list << B::Phone.new(type: "fax", content: fax)
            end
            list
          end

          def personal_emails(suffix)
            email = attr("email#{suffix}")
            email.nil? || email.empty? ? [] : [email]
          end

          # The legacy relation_supersedes_self stub: present supersedes
          # attributes (even empty) produce a supersedes relation carrying the
          # supplied date, edition and draft, each omitted when empty.
          def relations
            list = []
            suffix = ""
            i = 1
            loop do
              date = attr("supersedes-date#{suffix}")
              draft = attr("supersedes-draft#{suffix}")
              edition = attr("supersedes-edition#{suffix}")
              break if date.nil? && draft.nil? && edition.nil?

              bibitem = B::ItemData.new
              unless date.to_s.empty?
                bibitem.date = [date_model(
                  edition.to_s.empty? ? "circulated" : "published",
                  date.to_s,
                )]
              end
              bibitem.edition = edition.to_s unless edition.to_s.empty?
              unless draft.to_s.empty?
                bibitem.version = [B::Version.new(content: draft.to_s)]
              end
              list << B::Relation.new(type: "supersedes", bibitem: bibitem)
              i += 1
              suffix = "_#{i}"
            end
            list.concat(supersession_relations)
            list
          end

          # The legacy `:supersedes:` and `:superseded-by:` attributes name
          # related documents; each becomes a relation carrying a placeholder
          # title and the document identifier.
          def supersession_relations
            list = []
            { "supersedes" => "supersedes",
              "superseded-by" => "supersededBy" }.each do |name, type|
              csv_split(attr(name)).each do |identifier|
                bibitem = B::ItemData.new(
                  title: [B::Title.new(content: "--")],
                  docidentifier: [B::Docidentifier.new(content: identifier)],
                )
                list << B::Relation.new(type: type, bibitem: bibitem)
              end
            end
            list
          end

          def sponsor_contributors
            list = []
            csv_split(attr("sponsor")).each do |name|
              list << contributor("enabler", organization: organization(name))
            end
            csv_split(attr("authorizer")).each do |name|
              list << contributor("authorizer", organization: organization(name))
            end
            list
          end

          def committee_contributors
            types = committee_types
            return [] unless committee_number_or_name?(types.first)

            agency = attr("#{types.first}-agency") || default_publisher_name
            subdivisions = types.filter_map { |type| committee_subdivision(type) }
            return [] if subdivisions.empty?

            add_full_committee_identifier(subdivisions)
            organization = B::Organization.new(
              name: [B::TypedLocalizedString.new(content: agency)],
              subdivision: subdivisions,
            )
            [contributor("author", description: "committee",
                                  organization: organization)]
          end

          def committee_types
            types = Array(configuration.committee_types)
            types.empty? ? %w(committee) : types
          end

          def committee_number_or_name?(type)
            [attr("#{type}-number"), attr(type),
             attr("#{type}-en"), attr("#{type}-fr"),
             attr("#{type}-acronym")].any? do |value|
              !value.nil?
            end
          end

          def committee_subdivision(type)
            names = []
            names << typed_name(attr(type))
            names << typed_name(attr("#{type}-en"), "en")
            names << typed_name(attr("#{type}-fr"), "fr")
            names.compact!
            identifier = committee_identifier(type)
            return nil if names.empty? && identifier.nil?

            B::Subdivision.new(
              type: type.sub(/\Aapproval-/, "").tr("-", " ").capitalize,
              subtype: nonempty_attribute("#{type}-type"),
              name: names,
              identifier: [identifier && B::OrganizationType::Identifier.new(
                content: identifier,
              )].compact,
            )
          end

          def typed_name(value, lang = nil)
            return nil if value.nil? || value.empty?

            B::TypedLocalizedString.new(content: value, language: lang)
          end

          # The acronym names the group when supplied; otherwise the group
          # type letter and number compose its identifier (e.g. "C 3").
          def committee_identifier(type)
            acronym = nonempty_attribute("#{type}-acronym")
            return acronym if acronym

            number = nonempty_attribute("#{type}-number")
            return nil unless number

            code = nonempty_attribute("#{type}-type")
            code = "" if code == "Other"
            "#{code} #{number}".strip
          end

          # The legacy full committee identifier joins every subdivision's
          # identifier (e.g. the committee acronym and the workgroup acronym).
          def add_full_committee_identifier(subdivisions)
            target = subdivisions.find { |s| !Array(s.identifier).empty? }
            return unless target

            identifiers = subdivisions.flat_map do |subdivision|
              Array(subdivision.identifier).map(&:content)
            end.compact
            return if identifiers.empty?

            target.identifier = Array(target.identifier) +
              [B::OrganizationType::Identifier.new(
                content: identifiers.join("/"), type: "full",
              )]
          end

          def nonempty_attribute(name)
            value = attr(name)
            value.nil? || value.empty? ? nil : value
          end

          def contributor(role, organization: nil, description: nil)
            role_model = B::Contributor::Role.new(type: role)
            if description
              role_model.description = [
                B::LocalizedMarkedUpString.new(content: description),
              ]
            end
            B::Contributor.new(role: [role_model], organization: organization)
          end

          def organization(name, abbreviation = nil)
            abbreviation ||= organization_abbreviation(name)
            B::Organization.new(
              name: [B::TypedLocalizedString.new(content: name.to_s)],
              abbreviation: (B::LocalizedString.new(content: abbreviation) if abbreviation),
            )
          end

          # The organization's abbreviation from the Relaton organization
          # register, falling back to the flavor's own abbreviation for its
          # publisher.
          def organization_abbreviation(name)
            value = name.to_s
            return org_short if value == default_publisher_name || value == org_short

            record = Relaton.organization(value) rescue nil
            abbreviation = record&.abbreviation&.to_s
            abbreviation.nil? || abbreviation.empty? ? nil : abbreviation
          end

          # ---- copyright, edition, version, status ----

          def copyright
            holder = attr("copyright-holder")
            holder = default_publisher_name if holder.nil? || holder.empty?
            year = attr("copyright-year") || Date.today.year
            [B::Copyright.new(
              from: year.to_s,
              owner: [B::ContributionInfo.new(
                organization: organization(holder,
                                           organization_abbreviation(holder)),
              )],
            )]
          end

          def edition
            value = attr("edition")
            value.nil? || value.empty? ? nil : B::Edition.new(content: value)
          end

          def version
            draft = attr("version")
            draft = attr("draft") if draft.nil? || draft.empty?
            draft = attr("revdate") if draft.nil? || draft.empty?
            return nil if draft.nil? || draft.empty?

            B::Version.new(content: draft)
          end

          def status
            stage_value = attr("status")
            stage_value = attr("docstage") if stage_value.nil? || stage_value.empty?
            stage_value = configuration.default_stage if stage_value.nil? || stage_value.empty?
            stage_value = "published" if stage_value.nil? || stage_value.empty?
            stage = B::Status::Stage.new(
              content: stage_value,
              abbreviation: attr("docstage-abbrev"),
            )
            substage_value = attr("substage")
            substage = if substage_value && !substage_value.empty?
                         B::Status::Stage.new(content: substage_value)
                       end
            B::Status.new(stage: stage, substage: substage,
                          iteration: attr("iteration"))
          end

          # ---- extension ----

          def extension
            ext = JcgmExt.new(
              doctype: ::Relaton::Bipm::Doctype.new(content: doctype),
              flavor: "jcgm",
              comment_period: comment_period,
              structuredidentifier: structured_identifier,
              si_aspect: si_aspect,
              meeting_note: attr("meeting-note"),
            )
            ext.schema_version = nil
            ext
          end

          def comment_period
            from = comment_period_date(attr("comment-period-from"))
            to = comment_period_date(attr("comment-period-to"))
            return nil if from.nil? && to.nil?

            ::Relaton::Bipm::CommentPeriod.new(from: from, to: to)
          end

          def comment_period_date(value)
            return nil if value.nil? || value.empty?

            Date.iso8601(value)
          rescue ArgumentError
            nil
          end

          def doctype
            value = attr("doctype")
            value = nil if value.nil? || value.empty? || value == "article"
            return value if value && valid_doctype?(value)

            configuration.default_doctype || "brochure"
          end

          def valid_doctype?(value)
            types = configuration.doctypes
            return false if types.nil?
            return types.key?(value) if types.is_a?(Hash)

            Array(types).include?(value)
          end

          def si_aspect
            value = attr("si-aspect")
            value.nil? || value.empty? ? nil : value
          end

          def structured_identifier
            fields = {
              docnumber: attr("docnumber"),
              part: attr("partnumber"),
              appendix: attr("appendix-id"),
            }.reject { |_, value| value.nil? || value.empty? }
            return nil if fields.empty?

            ::Relaton::Bipm::StructuredIdentifier.new(**fields)
          end

          def csv_split(value)
            return [] if value.nil? || value.empty?

            value.split(/,\s*/).map(&:strip).reject(&:empty?)
          end
        end
      end
    end
  end
end
