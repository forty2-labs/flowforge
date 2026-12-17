-- CreateEnum
CREATE TYPE "EntryStatus" AS ENUM ('DRAFT', 'CHANGED', 'PUBLISHED', 'ARCHIVED');

-- CreateEnum
CREATE TYPE "MediaKind" AS ENUM ('image', 'video', 'audio', 'document');

-- CreateEnum
CREATE TYPE "ReferenceSource" AS ENUM ('DRAFT', 'PUBLISHED');

-- CreateTable
CREATE TABLE "ContentType" (
    "id" TEXT NOT NULL,
    "workspaceId" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "apiId" TEXT NOT NULL,
    "description" TEXT NOT NULL DEFAULT '',
    "schema" JSONB NOT NULL,
    "builtIn" BOOLEAN NOT NULL DEFAULT false,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "ContentType_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Entry" (
    "id" TEXT NOT NULL,
    "workspaceId" TEXT NOT NULL,
    "contentTypeId" TEXT NOT NULL,
    "draft" JSONB NOT NULL DEFAULT '{}',
    "published" JSONB,
    "status" "EntryStatus" NOT NULL DEFAULT 'DRAFT',
    "revision" INTEGER NOT NULL DEFAULT 0,
    "title" TEXT NOT NULL DEFAULT '',
    "slug" TEXT,
    "createdById" TEXT NOT NULL,
    "updatedById" TEXT NOT NULL,
    "publishedById" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "publishedAt" TIMESTAMP(3),
    "archivedAt" TIMESTAMP(3),

    CONSTRAINT "Entry_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "MediaAsset" (
    "id" TEXT NOT NULL,
    "workspaceId" TEXT NOT NULL,
    "storageKey" TEXT NOT NULL,
    "fileName" TEXT NOT NULL,
    "mimeType" TEXT NOT NULL,
    "kind" "MediaKind" NOT NULL,
    "sizeBytes" INTEGER NOT NULL,
    "width" INTEGER,
    "height" INTEGER,
    "altText" TEXT NOT NULL DEFAULT '',
    "tags" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "uploadedById" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "MediaAsset_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "EntryReference" (
    "fromEntryId" TEXT NOT NULL,
    "toEntryId" TEXT NOT NULL,
    "fieldApiId" TEXT NOT NULL,
    "source" "ReferenceSource" NOT NULL,

    CONSTRAINT "EntryReference_pkey" PRIMARY KEY ("fromEntryId","source","fieldApiId","toEntryId")
);

-- CreateIndex
CREATE UNIQUE INDEX "ContentType_workspaceId_apiId_key" ON "ContentType"("workspaceId", "apiId");

-- CreateIndex
CREATE INDEX "Entry_workspaceId_status_updatedAt_idx" ON "Entry"("workspaceId", "status", "updatedAt");

-- CreateIndex
CREATE INDEX "Entry_workspaceId_contentTypeId_updatedAt_idx" ON "Entry"("workspaceId", "contentTypeId", "updatedAt");

-- CreateIndex
CREATE INDEX "Entry_workspaceId_createdById_idx" ON "Entry"("workspaceId", "createdById");

-- CreateIndex
CREATE UNIQUE INDEX "Entry_workspaceId_slug_key" ON "Entry"("workspaceId", "slug");

-- CreateIndex
CREATE UNIQUE INDEX "MediaAsset_storageKey_key" ON "MediaAsset"("storageKey");

-- CreateIndex
CREATE INDEX "MediaAsset_workspaceId_kind_createdAt_idx" ON "MediaAsset"("workspaceId", "kind", "createdAt");

-- CreateIndex
CREATE INDEX "MediaAsset_tags_idx" ON "MediaAsset" USING GIN ("tags");

-- CreateIndex
CREATE INDEX "EntryReference_toEntryId_idx" ON "EntryReference"("toEntryId");

-- AddForeignKey
ALTER TABLE "ContentType" ADD CONSTRAINT "ContentType_workspaceId_fkey" FOREIGN KEY ("workspaceId") REFERENCES "Workspace"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Entry" ADD CONSTRAINT "Entry_workspaceId_fkey" FOREIGN KEY ("workspaceId") REFERENCES "Workspace"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Entry" ADD CONSTRAINT "Entry_contentTypeId_fkey" FOREIGN KEY ("contentTypeId") REFERENCES "ContentType"("id") ON DELETE NO ACTION ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Entry" ADD CONSTRAINT "Entry_createdById_fkey" FOREIGN KEY ("createdById") REFERENCES "User"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Entry" ADD CONSTRAINT "Entry_updatedById_fkey" FOREIGN KEY ("updatedById") REFERENCES "User"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Entry" ADD CONSTRAINT "Entry_publishedById_fkey" FOREIGN KEY ("publishedById") REFERENCES "User"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "MediaAsset" ADD CONSTRAINT "MediaAsset_workspaceId_fkey" FOREIGN KEY ("workspaceId") REFERENCES "Workspace"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "MediaAsset" ADD CONSTRAINT "MediaAsset_uploadedById_fkey" FOREIGN KEY ("uploadedById") REFERENCES "User"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "EntryReference" ADD CONSTRAINT "EntryReference_fromEntryId_fkey" FOREIGN KEY ("fromEntryId") REFERENCES "Entry"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "EntryReference" ADD CONSTRAINT "EntryReference_toEntryId_fkey" FOREIGN KEY ("toEntryId") REFERENCES "Entry"("id") ON DELETE NO ACTION ON UPDATE CASCADE;

-- Written by hand: Prisma cannot express the rest.

-- A live status always has a published snapshot, and no other status keeps
-- one. See "An entry keeps its draft and its published snapshot in one row"
-- in docs/decisions.md.
ALTER TABLE "Entry" ADD CONSTRAINT "Entry_published_matches_status_check"
  CHECK (("status" IN ('PUBLISHED', 'CHANGED')) = ("published" IS NOT NULL));

-- Keep drafts, unpublished content and media metadata out of Supabase's REST
-- API even if the event trigger that enables RLS is missing. Prisma connects
-- as the table owner and is unaffected.
ALTER TABLE "ContentType" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "Entry" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "MediaAsset" ENABLE ROW LEVEL SECURITY;
ALTER TABLE "EntryReference" ENABLE ROW LEVEL SECURITY;
