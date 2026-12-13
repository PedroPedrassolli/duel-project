const CONTACT_EMAIL = "pedropedrassolli@outlook.com";

export function ContactEmail() {
  return <a href={`mailto:${CONTACT_EMAIL}`}>{CONTACT_EMAIL}</a>;
}
