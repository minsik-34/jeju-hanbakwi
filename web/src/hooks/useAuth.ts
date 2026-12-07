"use client";

import { useEffect, useState } from "react";
import type { Session } from "@supabase/supabase-js";
import { getSupabaseClient } from "@/lib/supabase";
import { formatGoogleSignInError } from "@/lib/authError";
import { useLang } from "@/lib/i18n/useLang";

export function useAuth() {
  const lang = useLang();
  const client = getSupabaseClient();
  const [session, setSession] = useState<Session | null>(null);
  const [ready, setReady] = useState(client === null);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (!client) return;

    const { data: { subscription } } = client.auth.onAuthStateChange((_event, nextSession) => {
      setSession(nextSession);
      setReady(true);
    });
    void client.auth.getSession().then(({ data, error: sessionError }) => {
      setSession(data.session);
      setError(sessionError?.message ?? null);
      setReady(true);
    });
    return () => subscription.unsubscribe();
  }, [client]);

  async function signInWithGoogle(path = "/chat") {
    if (!client) return;
    setError(null);
    const { error: signInError } = await client.auth.signInWithOAuth({
      provider: "google",
      options: { redirectTo: `${window.location.origin}${path}` },
    });
    if (signInError) setError(formatGoogleSignInError(signInError.message, lang));
  }

  async function signOut() {
    if (!client) return;
    const { error: signOutError } = await client.auth.signOut();
    if (signOutError) setError(signOutError.message);
  }

  return {
    session,
    ready,
    configured: client !== null,
    error,
    signInWithGoogle,
    signOut,
  };
}
