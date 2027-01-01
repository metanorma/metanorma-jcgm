# frozen_string_literal: true

require "bundler/setup"
require "rspec/matchers"
require "metanorma-jcgm"
require "metanorma"

RSpec.describe Metanorma::Jcgm::Document::Builder do
  SOURCE = <<~ADOC
    = Test document
    :docnumber: 999
    :docstage: in-force
    :doctype: guide
    :edition: 1
    :copyright-year: 2026
    :language: en
    :title-en: Main title
    :title-part-en: Part title
    :title-provenance-en: Provenance note
    :committee-acronym: JCGM
    :committee-en: Joint Committee for Guides in Metrology
    :committee-fr: Comité commun pour les guides en métrologie
    :published-date: 2026-01

    [.preface]
    == Foreword

    Foreword text.

    == Introduction

    Introduction text.

    == Scope

    Scope text.

    [[cls_2]]
    == Definitions

    [[scls_2-3]]
    [heading=terms and definitions]
    === Terms specific

    [[scls_2-3-1]]
    ==== ((widget))

    definition of widget

    NOTE: a note on widget

    [example]
    An example of a widget.

    alt:[((gadget))]

    [.source]
    <<ref1>>, definition 1.1

    [appendix,obligation=normative]
    == Annex A

    Annex text.

    [bibliography]
    == Bibliography

    * [[[ref1,1]]], ISO 1, Title.

    [index]
    == Alphabetical index

    index:see[widget,gadget]
  ADOC

  def build(source = SOURCE)
    core = Metanorma::Document::Builder::Source.parse(
      source, format: :asciidoc, resolve_includes: false,
    )
    node = Metanorma::Document::Builder::Attributes.from_document(
      core, filename: "test.adoc", backend: :jcgm, output_dir: Dir.pwd,
      novalid: true, log: nil,
    )
    converter = Metanorma::Document::Builder::FlavorConverter.for(:jcgm, node)
    Metanorma::Document::Builder.build(
      core, root_class: Metanorma::Jcgm::Document::Root,
      converter: converter, node: node,
    )
  end

  it "builds the JCGM bibliographic record from the document attributes" do
    bibdata = build.bibdata
    expect(bibdata).to be_a(Metanorma::Jcgm::Document::Metadata::JcgmBibliographicItem)
    expect(bibdata.type).to eq("standard")
    expect(bibdata.docnumber).to eq("999")
    identifier = bibdata.doc_identifier.first
    expect(identifier.type).to eq("JCGM")
    expect(identifier.value).to eq("JCGM 999")
    expect(identifier.primary).to be(true)

    titles = bibdata.titles.items.map(&:value)
    expect(titles).to include("Main title", "Part title", "Provenance note")
    localized = bibdata.title_for("en")
    expect(localized.title_main.value).to eq("Main title")
    expect(localized.title_part.value).to eq("Part title")

    authors = bibdata.contributor.select do |contributor|
      contributor.role.any? { |role| role.type == "author" && role.description.empty? }
    end
    expect(Array(authors.first.organization.name.first.content).join)
      .to eq("Joint Committee for Guides in Metrology")
    expect(authors.first.organization.to_xml).to include("JCGM")

    committee = bibdata.contributor.find do |contributor|
      contributor.role.any? { |role| role.to_xml.include?("committee") }
    end
    expect(committee).not_to be_nil
    expect(
      committee.organization.subdivision.first.name
        .map { |name| Array(name.content).join },
    ).to include("Joint Committee for Guides in Metrology")

    expect(bibdata.edition.first.content).to eq("1")
    expect(bibdata.status.stage.first.value).to eq(["in-force"])
    expect(bibdata.copyright.first.from.content).to eq("2026")
    expect(bibdata.ext.doctype_element.first.value).to eq("guide")
    expect(bibdata.ext.flavor).to eq("jcgm")
    expect(bibdata.ext.structuredidentifier.docnumber).to eq("999")
  end

  it "builds the preface, annex, bibliography and index section" do
    root = build
    expect(root.preface.foreword.title.to_xml).to include("Foreword")
    expect(root.preface.introduction.title.to_xml).to include("Introduction")
    expect(root.sections.clause.first.title.to_xml).to include("Scope")
    expect(root.sections.clause.first.type).to eq("scope")
    expect(root.annex.first.title.to_xml).to include("Annex A")
    references = root.bibliography.references.first
    expect(references.references.size).to eq(1)
    expect(references.references.first.to_xml).to include("ISO 1, Title.")
    expect(root.indexsect.title.to_xml).to include("Alphabetical index")
    expect(root.indexsect.to_xml).to include("index-xref")
    expect(root.sections.clause.map { |clause| clause.title&.to_xml }.join)
      .not_to include("Alphabetical index")
  end

  it "builds terms with designations, notes, examples and sources" do
    root = build
    definitions = root.sections.clause.find { |clause| clause.anchor == "cls_2" }
    terms = definitions.terms.first
    expect(terms.title.to_xml).to include("Terms specific")
    term = terms.terms.first
    expect(term.anchor).to eq("scls_2-3-1")
    expect(term.preferred.first.expression.name.first.to_xml).to include("widget")
    expect(term.admitted.first.expression.name.first.to_xml).to include("gadget")
    expect(term.definition.first.verbalexpression.paragraph.first.to_xml)
      .to include("definition of widget")
    expect(term.note.first.p.first.to_xml).to include("a note on widget")
    expect(term.example.first.p.first.to_xml)
      .to include("An example of a widget.")
    source = term.source.first
    expect(source.origin.bibitemid).to eq("ref1")
    expect(source.status).to eq("modified")
    expect(source.type).to eq("authoritative")
    expect(source.modification.p.first.to_xml).to include("definition 1.1")
  end

  it "builds a top-level terms clause with nested terms sections" do
    document = <<~ADOC
      = Terms test
      :docnumber: 2
      :language: en

      == Scope

      Scope text.

      == Terms and definitions

      [.boilerplate]
      === Intro text

      Introductory paragraph.

      [[sec_3.1]]
      === Terms related to widgets

      [[sec_3.1.1]]
      ==== ((widget))

      definition of widget
    ADOC
    root = build(document)
    clause = root.sections.clause.find { |c| c.type == "terms" }
    expect(clause).not_to be_nil
    expect(clause.title.to_xml).to include("Terms and definitions")
    expect(clause.to_xml).to include("Introductory paragraph.")
    terms = clause.terms.first
    expect(terms.anchor).to eq("sec_3.1")
    expect(terms.terms.first.anchor).to eq("sec_3.1.1")
  end

  it "inserts the legacy terms boilerplate in terms sections" do
    document = <<~ADOC
      = Terms boilerplate test
      :docnumber: 3
      :language: en

      [heading=terms and definitions]
      == Terms specific

      === ((widget))

      definition of widget

      == Terms and Definitions
    ADOC
    xml = build(document).sections.to_xml
    expect(xml).to include(
      "For the purposes of this document, the following terms and definitions apply.",
    )
    expect(xml).to include(
      "No terms and definitions are listed in this document.",
    )
  end
end
