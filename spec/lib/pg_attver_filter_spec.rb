# frozen_string_literal: true

require 'rails_helper'

RSpec.describe PgAttverFilter do
  describe '.call' do
    it 'removes the statements that set only pg_attver' do
      sql = <<~DUMP
        CREATE TABLE public.users (
            id bigint NOT NULL
        );
        ALTER TABLE ONLY public.users ALTER COLUMN id SET (pg_attver=742676640);
        ALTER TABLE ONLY public.users ALTER COLUMN email_address SET (pg_attver=742676640);


        --
      DUMP

      expect(described_class.call(sql)).to eq(<<~DUMP)
        CREATE TABLE public.users (
            id bigint NOT NULL
        );


        --
      DUMP
    end

    it 'keeps the other options of a statement that also sets pg_attver' do
      sql = "ALTER TABLE ONLY public.users ALTER COLUMN id SET (n_distinct='-1', pg_attver=742676640);\n"

      expect(described_class.call(sql)).to eq("ALTER TABLE ONLY public.users ALTER COLUMN id SET (n_distinct='-1');\n")
    end

    it 'leaves statements without pg_attver unchanged' do
      sql = <<~DUMP
        ALTER TABLE ONLY public.users ALTER COLUMN id SET DEFAULT nextval('public.users_id_seq'::regclass);
        ALTER TABLE ONLY public.users ALTER COLUMN id SET (n_distinct='-1');
      DUMP

      expect(described_class.call(sql)).to eq(sql)
    end
  end
end
