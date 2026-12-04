const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const {
  Timestamp,
  doc,
  setDoc,
  updateDoc,
  writeBatch,
} = require('firebase/firestore');

const rules = fs.readFileSync(path.join(__dirname, '..', '..', 'firestore.rules'), 'utf8');

function post(authorId, likeCount = 0, commentCount = 0) {
  return {
    authorId,
    body: 'A sample post',
    likeCount,
    commentCount,
    createdAt: Timestamp.now(),
    deletedAt: null,
    undoExpiresAt: null,
    removedByAdmin: false,
  };
}

test('post and counter writes must match their related documents', async (t) => {
  const env = await initializeTestEnvironment({
    projectId: 'demo-campusconnect-rules',
    firestore: { rules },
  });

  try {
    await env.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();
      for (const uid of ['owner', 'member', 'stranger']) {
        await setDoc(doc(db, 'users', uid), {
          role: 'USER',
          organizationVerified: false,
        });
      }

      await setDoc(doc(db, 'posts', 'post-edit'), post('owner'));
      await setDoc(doc(db, 'posts', 'post-like'), post('owner'));
      await setDoc(doc(db, 'posts', 'post-like-only'), post('owner'));
      await setDoc(doc(db, 'posts', 'post-like-delete'), post('owner', 1));
      await setDoc(doc(db, 'posts', 'post-comment'), post('owner'));
      await setDoc(doc(db, 'posts', 'post-comment-only'), post('owner'));
      await setDoc(doc(db, 'posts', 'post-comment-delete'), post('owner', 0, 1));
      await setDoc(
        doc(db, 'users', 'member', 'likes', 'post-like-delete'),
        { createdAt: Timestamp.now() }
      );
      await setDoc(
        doc(db, 'posts', 'post-comment-delete', 'comments', 'comment-delete'),
        {
          authorId: 'member',
          author: 'Member',
          body: 'A comment',
          createdAt: Timestamp.now(),
        }
      );
    });

    const ownerDb = env.authenticatedContext('owner').firestore();
    const memberDb = env.authenticatedContext('member').firestore();
    const strangerDb = env.authenticatedContext('stranger').firestore();

    await t.test('authors may soft-delete but cannot alter post identity or content', async () => {
      await assertSucceeds(
        updateDoc(doc(ownerDb, 'posts', 'post-edit'), {
          deletedAt: Timestamp.now(),
          undoExpiresAt: Timestamp.fromDate(new Date(Date.now() + 10_000)),
        })
      );
      await assertFails(
        updateDoc(doc(ownerDb, 'posts', 'post-edit'), { authorId: 'member' })
      );
      await assertFails(
        updateDoc(doc(ownerDb, 'posts', 'post-edit'), { body: 'Changed by author' })
      );
    });

    await t.test('users cannot change counters without matching likes', async () => {
      await assertFails(
        updateDoc(doc(memberDb, 'posts', 'post-like'), { likeCount: 1 })
      );

      const likeBatch = writeBatch(memberDb);
      likeBatch.set(doc(memberDb, 'users', 'member', 'likes', 'post-like'), {
        createdAt: Timestamp.now(),
      });
      likeBatch.update(doc(memberDb, 'posts', 'post-like'), { likeCount: 1 });
      await assertSucceeds(likeBatch.commit());

      const likeOnlyBatch = writeBatch(memberDb);
      likeOnlyBatch.set(
        doc(memberDb, 'users', 'member', 'likes', 'post-like-only'),
        { createdAt: Timestamp.now() }
      );
      await assertFails(likeOnlyBatch.commit());

      const unlikeBatch = writeBatch(memberDb);
      unlikeBatch.delete(doc(memberDb, 'users', 'member', 'likes', 'post-like-delete'));
      unlikeBatch.update(doc(memberDb, 'posts', 'post-like-delete'), { likeCount: 0 });
      await assertSucceeds(unlikeBatch.commit());
    });

    await t.test('comment creation and count changes must be atomic', async () => {
      await assertFails(
        updateDoc(doc(memberDb, 'posts', 'post-comment'), {
          commentCount: 1,
          lastCommentMutationId: 'fake-comment',
        })
      );

      const commentBatch = writeBatch(memberDb);
      commentBatch.set(
        doc(memberDb, 'posts', 'post-comment', 'comments', 'comment-create'),
        {
          authorId: 'member',
          author: 'Member',
          body: 'A comment',
          createdAt: Timestamp.now(),
        }
      );
      commentBatch.update(doc(memberDb, 'posts', 'post-comment'), {
        commentCount: 1,
        lastCommentMutationId: 'comment-create',
      });
      await assertSucceeds(commentBatch.commit());

      const commentOnlyBatch = writeBatch(memberDb);
      commentOnlyBatch.set(
        doc(memberDb, 'posts', 'post-comment-only', 'comments', 'comment-only'),
        {
          authorId: 'member',
          author: 'Member',
          body: 'A comment without its counter update',
          createdAt: Timestamp.now(),
        }
      );
      await assertFails(commentOnlyBatch.commit());

      const commentDeleteBatch = writeBatch(memberDb);
      commentDeleteBatch.delete(
        doc(memberDb, 'posts', 'post-comment-delete', 'comments', 'comment-delete')
      );
      commentDeleteBatch.update(doc(memberDb, 'posts', 'post-comment-delete'), {
        commentCount: 0,
        lastCommentMutationId: 'comment-delete',
      });
      await assertSucceeds(commentDeleteBatch.commit());
    });

    await t.test('nonmembers cannot mutate another author’s post', async () => {
      await assertFails(
        updateDoc(doc(strangerDb, 'posts', 'post-edit'), {
          deletedAt: Timestamp.now(),
          undoExpiresAt: Timestamp.now(),
        })
      );
    });
  } finally {
    await env.cleanup();
  }
});
