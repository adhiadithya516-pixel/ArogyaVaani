
require("dotenv").config();

const fs = require("fs");
const path = require("path");

const {
    supabase,
    STORAGE_BUCKET,
    uploadFile,
    generateSignedUrl,
    deleteFile,
} = require("../src/services/supabaseService");

async function testSupabaseStorage() {
    let uploadedPath = null;
    let testPassed = false;

    const firebaseUid = "supabase-live-test-user";

    const imagePath = path.join(
        __dirname,
        "fixtures",
        "sample.jpg"
    );

    try {
        console.log("\n--- SUPABASE LIVE STORAGE TEST ---\n");

        // ==========================================
        // 1. LOAD TEST IMAGE
        // ==========================================

        const buffer = fs.readFileSync(imagePath);

        const file = {
            buffer,
            mimetype: "image/jpeg",
            size: buffer.length,
        };

        console.log("1. Test image loaded successfully.");
        console.log("   Image size:", buffer.length, "bytes");


        // ==========================================
        // 2. UPLOAD IMAGE
        // ==========================================

        const uploadResult = await uploadFile(
            firebaseUid,
            file,
            "medicine-images"
        );

        uploadedPath = uploadResult.path;

        console.log("2. Upload successful.");
        console.log("   Bucket:", uploadResult.bucket);
        console.log("   File ID:", uploadResult.fileId);


        // ==========================================
        // 3. GENERATE SIGNED URL
        // ==========================================

        const signedUrl = await generateSignedUrl(
            firebaseUid,
            uploadedPath
        );

        if (!signedUrl) {
            throw new Error("Signed URL generation failed.");
        }

        console.log("3. Signed URL generated successfully.");
        console.log("   URL generated (not displayed for security).");


        // ==========================================
        // 4. DOWNLOAD IMAGE
        // ==========================================

        const { data, error } = await supabase.storage
            .from(STORAGE_BUCKET)
            .download(uploadedPath);

        if (error) {
            throw error;
        }

        if (!data) {
            throw new Error("Downloaded file is empty.");
        }

        const downloadedBuffer = Buffer.from(
            await data.arrayBuffer()
        );

        console.log("4. Download successful.");
        console.log(
            "   Downloaded size:",
            downloadedBuffer.length,
            "bytes"
        );


        // ==========================================
        // 5. VERIFY FILE INTEGRITY
        // ==========================================

        if (!downloadedBuffer.equals(buffer)) {
            throw new Error(
                "Downloaded file does not match uploaded file."
            );
        }

        console.log("5. File integrity verified.");


        // ==========================================
        // 6. TEST CROSS-USER ACCESS PROTECTION
        // ==========================================

        try {
            await generateSignedUrl(
                "another-test-user",
                uploadedPath
            );

            throw new Error(
                "Cross-user access was unexpectedly allowed."
            );

        } catch (error) {
            if (
                error.message !== "Unauthorized file access."
            ) {
                throw error;
            }

            console.log(
                "6. Cross-user access correctly rejected."
            );
        }


        // ==========================================
        // 7. DELETE FILE
        // ==========================================

        const deleteResult = await deleteFile(
            firebaseUid,
            uploadedPath
        );

        if (!deleteResult || !deleteResult.deleted) {
            throw new Error("File deletion was not successful.");
        }

        console.log("7. File deletion successful.");


        // ==========================================
        // 8. VERIFY DELETION
        // ==========================================

        const { data: deletedFile, error: downloadError } =
            await supabase.storage
                .from(STORAGE_BUCKET)
                .download(uploadedPath);

        if (!downloadError || deletedFile) {
            throw new Error(
                "Deleted file is still accessible."
            );
        }

        console.log(
            "8. Deleted file is no longer accessible."
        );

        // File has already been deleted.
        uploadedPath = null;

        testPassed = true;

        console.log(
            "\nALL LIVE STORAGE TESTS PASSED."
        );


    } catch (error) {
        console.error(
            "\nStorage test failed:",
            error.message
        );


    } finally {

        // ==========================================
        // CLEANUP TEMPORARY TEST FILE
        // ==========================================

        if (uploadedPath) {
            try {
                const cleanupResult = await deleteFile(
                    firebaseUid,
                    uploadedPath
                );

                if (cleanupResult.deleted) {
                    console.log(
                        "\nTemporary test file cleaned up."
                    );
                }

            } catch (cleanupError) {
                console.error(
                    "Test file cleanup failed:",
                    cleanupError.message
                );
            }
        }

        console.log(
            "\n--- LIVE STORAGE TEST FINISHED ---\n"
        );

        if (!testPassed) {
            process.exitCode = 1;
        }
    }
}


// ==========================================
// EXECUTE TEST
// ==========================================

testSupabaseStorage().catch((error) => {
    console.error("Unexpected test failure:", error);
    process.exitCode = 1;
});
