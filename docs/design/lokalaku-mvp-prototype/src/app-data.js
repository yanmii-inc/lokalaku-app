/* ============================================================
   Demo data
   Two fictional tenants. Photos are licensed public assets and
   are labelled as illustrative, not as photos of the tenants.
   ============================================================ */
const TENANTS = {
  cempaka: {
    key: 'cempaka',
    name: 'Ruang Warga Cempaka',
    shortName: 'Ruang Warga',
    type: 'Ruang warga & layanan lingkungan',
    kicker: 'Ruang warga · Cempaka, Bandung',
    keeper: { name: 'Wati', role: 'Pengurus harian' },
    greeting: 'Silakan kak, cari apa?',
    prompts: ['Buka hari ini?', 'Layanan surat', 'Lokasi di mana?'],
    bio: 'Ruang bersama untuk urusan kecil dan pertemuan warga. Membaca, menyalin berkas, belajar menjahit—atau sekadar mampir.',
    location: 'Cempaka, Bandung',
    address: 'Jl. Cempaka No. 14 (contoh), Cihapit, Bandung',
    locationNote: 'Patokan dekat taman baca lingkungan.',
    hours: [
      { days: 'Senin – Jumat', time: '08.00 – 16.00' },
      { days: 'Sabtu', time: '09.00 – 14.00' }
    ],
    contacts: {
      phone: '+62 000 0000 0101',
      whatsapp: '',
      email: ''
    },
    links: [{ label: 'Panduan surat warga', note: 'Tautan contoh' }],
    banner: 'cempakaBanner',
    bannerCaption: 'Suasana pasar jalanan di Bandung.',
    footerNote: 'Ruang warga & layanan lingkungan · Cempaka, Bandung',
    posts: [
      {
        id: 'c-p1', date: '2026-12-12', type: 'text',
        body: ['Layanan surat dan dokumen kembali seperti biasa. Bawa berkas asli dan salinan yang ingin dipindai.', 'Kalau ragu soal berkas yang perlu dibawa, tanya dulu lewat pesan.']
      },
      {
        id: 'c-p2', date: '2026-12-06', type: 'photo', photo: 'cempakaReading',
        body: ['Pojok baca sudah ditata ulang. Rak dibuat rendah supaya anak-anak bisa mengambil buku sendiri.'],
        caption: 'Ruang baca setelah ditata ulang.'
      },
      {
        id: 'c-p3', date: '2026-11-28', type: 'text',
        body: ['Kelas menjahit dasar membuka angkatan Januari. Empat pertemuan untuk pemula; mesin jahit dan kain latihan tersedia.']
      },
      {
        id: 'c-p4', date: '2026-11-18', type: 'photo', photo: 'cempakaBooks',
        body: ['Buku-buku baru untuk taman baca. Sebagian masih diberi label; tolong bantu kembalikan ke rak setelah dibaca.'],
        caption: 'Buku baru di rak taman baca.'
      },
      {
        id: 'c-p5', date: '2026-11-07', type: 'text',
        body: ['Halaman kecil di belakang mulai ditanami lagi. Kalau punya bibit lebih atau ingin ikut menyiram, bilang saja lewat pesan.']
      },
      {
        id: 'c-p6', date: '2026-10-24', type: 'text',
        body: ['Ruang meja panjang bisa dipakai untuk diskusi kecil warga tiap sore setelah pukul tiga.']
      }
    ]
  },

  sela: {
    key: 'sela',
    name: 'Studio Sela',
    shortName: 'Studio Sela',
    type: 'Studio keramik & lokakarya',
    kicker: 'Studio keramik · Sukaluyu, Bandung',
    keeper: { name: 'Sela', role: 'Pemilik studio' },
    greeting: 'Silakan kak, cari apa?',
    prompts: ['Kelas terdekat?', 'Bisa pemula?', 'Lokasi studio?'],
    bio: 'Studio keramik kecil untuk belajar bentuk, tanah, dan sabar. Satu roda pada satu waktu, tanpa perlu langsung jadi.',
    location: 'Sukaluyu, Bandung',
    address: 'Gg. Sela No. 8 (contoh), Sukaluyu, Bandung',
    locationNote: 'Masuk dari samping taman kecil Sukaluyu.',
    hours: [
      { days: 'Selasa – Sabtu', time: '09.00 – 16.00' },
      { days: 'Minggu – Senin', time: 'Dengan janji lewat pesan' }
    ],
    contacts: {
      phone: '+62 000 0000 0202',
      whatsapp: '+62 000 0000 0202',
      email: 'halo@studiosela.contoh'
    },
    links: [
      { label: 'Instagram · @studiosela.contoh', note: 'Sosial media' },
      { label: 'Catatan proses', note: 'Tautan contoh' }
    ],
    banner: 'selaBanner',
    bannerCaption: 'Meja panjang dan roda pembentuk di dalam studio.',
    footerNote: 'Studio keramik & lokakarya · Sukaluyu, Bandung',
    posts: [
      {
        id: 's-p1', date: '2026-12-10', type: 'text',
        body: ['Kelas roda dibuka Sabtu, 19 Desember, pukul 09.00–12.00. Kuota kecil supaya tiap orang dapat waktu di roda.']
      },
      {
        id: 's-p2', date: '2026-12-02', type: 'photo', photo: 'selaWheel',
        body: ['Roda berputar pelan. Tanah liat butuh waktu; tidak perlu langsung jadi.'],
        caption: 'Tanah di atas roda, sebelum dibentuk.'
      },
      {
        id: 's-p3', date: '2026-11-25', type: 'video',
        body: ['Pratinjau gerak roda pembentuk. Rekaman studio belum tersedia; ini studi gerak.'],
        title: 'Roda berputar',
        caption: 'Studi gerak roda pembentuk. Bukan rekaman video studio.'
      },
      {
        id: 's-p4', date: '2026-11-18', type: 'photo', photo: 'selaShelf',
        body: ['Rak karya setelah pembakaran. Warna glasir selalu berubah sedikit; itu bagian yang menyenangkan.'],
        caption: 'Karya yang selesai dibakar.'
      },
      {
        id: 's-p5', date: '2026-11-08', type: 'text',
        body: ['Catatan glasir: beberapa uji memakai tanah lokal dan abu. Hasilnya lebih hangat, tetapi tiap pembakaran bisa berbeda.']
      },
      {
        id: 's-p6', date: '2026-10-29', type: 'text',
        body: ['Rak pengeringan minggu ini penuh mangkuk teh kecil. Pembakaran biskuit dijadwalkan akhir pekan.']
      },
      {
        id: 's-p7', date: '2026-10-16', type: 'text',
        body: ['Lokakarya membentuk dengan tangan terbuka lagi untuk kelompok kecil maksimal lima orang.']
      }
    ]
  }
};
